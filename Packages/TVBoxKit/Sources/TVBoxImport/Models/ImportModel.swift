import Foundation
import Observation
import TVBoxData

/// Bringing history from another tracker: read the file, find its shows on TMDB, show what will come in, then save it.
@MainActor
@Observable
public final class ImportModel {
    public enum Phase: Equatable {
        case choosing
        case matching(shows: Int)
        case reviewing(ImportReview)
        case importing(ImportReview)
        case finished(added: Int, shows: Int)
        case unreadable(ImportError)
        case failedToSave(ImportReview, message: String)
    }

    public private(set) var phase: Phase = .choosing
    @ObservationIgnored private let userID: UUID
    @ObservationIgnored private let matcher: ShowMatcher
    @ObservationIgnored private let watched: any WatchedBackend
    @ObservationIgnored private let onImported: @MainActor () async -> Void

    public init(userID: UUID, matcher: ShowMatcher, watched: any WatchedBackend, onImported: @escaping @MainActor () async -> Void) {
        self.userID = userID
        self.matcher = matcher
        self.watched = watched
        self.onImported = onImported
    }

    /// Reads a chosen file and finds its shows, ending on the review, or on why the file can't be used.
    public func read(_ data: Data) async {
        let history: ImportedHistory
        do {
            history = try HistoryFile.read(data)
        } catch {
            phase = .unreadable(error)
            return
        }
        phase = .matching(shows: history.shows.count)
        let matches = await matcher.match(history.shows.map(\.id))
        let review = ImportReview(history: history, matches: matches)
        phase = review.shows.isEmpty ? .unreadable(.noEpisodes) : .reviewing(review)
    }

    /// Saves the reviewed episodes, then has the library read itself again so every screen shows them.
    public func save(now: Date = .now) async {
        guard case let .reviewing(review) = phase else { return }
        phase = .importing(review)
        do {
            let added = try await watched.importEpisodes(review.rows(userID: userID, now: now))
            await onImported()
            phase = .finished(added: added, shows: review.shows.count)
        } catch {
            phase = .failedToSave(review, message: DataError.message(for: error))
        }
    }

    /// What's about to come in, while it's reviewed, while it saves, and after it failed to save.
    public var review: ImportReview? {
        switch phase {
        case let .reviewing(review), let .importing(review), let .failedToSave(review, _): review
        default: nil
        }
    }

    /// Why the last save failed, until it's dismissed.
    public var saveError: String? {
        if case let .failedToSave(_, message) = phase { message } else { nil }
    }

    /// Back to the review after a failed save, ready to try again.
    public func dismissSaveError() {
        guard case let .failedToSave(review, _) = phase else { return }
        phase = .reviewing(review)
    }

    /// Goes back to choosing a file.
    public func startOver() {
        phase = .choosing
    }
}
