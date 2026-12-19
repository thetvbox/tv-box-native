import Foundation
import Observation
import TVBoxData

/// Bringing in history from anywhere: read what was brought, find its shows on TMDB as they appear, review, then save it.
@MainActor
@Observable
public final class ImportModel {
    public enum Phase: Equatable {
        case choosing
        /// Reading and finding shows; the ones found so far, newest last.
        case reading(found: [ShowRef])
        case reviewing(ImportReview)
        case importing(ImportReview)
        case finished(added: Int, shows: Int)
        case unreadable(ImportError)
        case failedToSave(ImportReview, message: String)
    }

    public private(set) var phase: Phase = .choosing
    /// Whether Apple Intelligence is helping read, so the reading screen can say so.
    public let isIntelligent: Bool
    @ObservationIgnored private let userID: UUID
    @ObservationIgnored private let documents: DocumentReader
    @ObservationIgnored private let claimReader: ClaimReader
    @ObservationIgnored private let resolver: ClaimResolver
    @ObservationIgnored private let watched: any WatchedBackend
    @ObservationIgnored private let onImported: @MainActor () async -> Void

    public init(
        userID: UUID,
        tmdb: any TmdbService,
        watched: any WatchedBackend,
        reading: ImportReading,
        onImported: @escaping @MainActor () async -> Void
    ) {
        self.userID = userID
        documents = DocumentReader(vision: reading.vision)
        claimReader = ClaimReader(interpreter: reading.interpreter)
        isIntelligent = reading.interpreter != nil
        resolver = ClaimResolver(matcher: ShowMatcher(tmdb: tmdb), now: reading.now)
        self.watched = watched
        self.onImported = onImported
    }

    /// Reads everything brought at once, such as several screenshots, and ends on the review, or on why nothing came of it.
    public func read(_ inputs: [ImportInput]) async {
        phase = .reading(found: [])
        var known: [ImportedEpisode] = []
        var sources: [HistorySource] = []
        var claims: [WatchClaim] = []
        var readAnything = false
        for input in inputs {
            let document = await documents.read(input)
            if case let .history(history) = document {
                known += history.shows.flatMap(\.episodes)
                sources.append(history.source)
                readAnything = true
            } else {
                readAnything = readAnything || !document.isEmpty
                claims += await claimReader.claims(in: document)
                sources.append(.document)
            }
        }
        let history = known.isEmpty ? nil : ImportedHistory(source: .document, watches: known)
        let resolved = await resolver.resolve(claims: claims, known: history) { [weak self] show in await self?.found(show) }
        let source = Set(sources).count == 1 ? sources.first ?? .document : .document
        let review = ImportReview(source: source, shows: resolved.shows, unmatched: resolved.unmatched)
        if review.shows.isEmpty && review.mentioned.isEmpty {
            phase = .unreadable(readAnything ? .noEpisodes : .unrecognizedFile)
        } else {
            phase = .reviewing(review)
        }
    }

    /// Reads a show's episodes again as one of the other shows its name could mean.
    public func choose(_ alternative: ShowRef, for show: ReviewedShow) async {
        guard let review = review,
              let chosen = await resolver.review(show.claims, asShow: alternative.id) else { return }
        phase = .reviewing(review.replacing(show.id, with: chosen))
    }

    /// Adds every aired episode of a show that was only named.
    public func addAllEpisodes(of show: ReviewedShow) async {
        guard let review,
              let whole = await resolver.review([WatchClaim(title: show.show.name, span: .show)], asShow: show.id)
        else { return }
        phase = .reviewing(review.replacing(show.id, with: whole))
    }

    /// Keeps an unclear match as it is, once the member has looked.
    public func confirm(_ show: ReviewedShow) {
        guard let review else { return }
        phase = .reviewing(review.replacing(show.id, with: show.confirmed))
    }

    /// Leaves a show out of the import.
    public func remove(_ show: ReviewedShow) {
        guard let review else { return }
        phase = .reviewing(review.removing(show.id))
    }

    /// Saves the reviewed episodes, undated ones as the member chose, then has the library read itself again.
    public func save(undated: UndatedChoice = .dateUnknown) async {
        guard case let .reviewing(review) = phase else { return }
        phase = .importing(review)
        do {
            let added = try await watched.importEpisodes(review.rows(userID: userID, undated: undated))
            phase = .finished(added: added, shows: review.shows.count)
        } catch {
            phase = .failedToSave(review, message: DataError.message(for: error))
            return
        }
        // The member sees it's done straight away; the library reads itself again behind the finish screen.
        await onImported()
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

    /// Goes back to choosing what to import.
    public func startOver() {
        phase = .choosing
    }

    private func found(_ show: ShowRef) {
        guard case let .reading(found) = phase, !found.contains(where: { $0.id == show.id }) else { return }
        phase = .reading(found: found + [show])
    }
}

/// How the import reads: the app's eyes for pictures and PDFs, and Apple Intelligence where the device has it.
public nonisolated struct ImportReading: Sendable {
    let vision: any DocumentVision
    let interpreter: (any HistoryInterpreter)?
    let now: @Sendable () -> Date

    public init(vision: any DocumentVision, interpreter: (any HistoryInterpreter)?, now: @escaping @Sendable () -> Date = { .now }) {
        self.vision = vision
        self.interpreter = interpreter
        self.now = now
    }
}

extension ImportDocument {
    /// True when nothing at all could be read, such as a blank screenshot.
    nonisolated var isEmpty: Bool {
        switch self {
        case .history: false
        case let .table(rows): rows.allSatisfy { $0.allSatisfy(\.isEmpty) }
        case let .text(text): text.allSatisfy(\.isWhitespace)
        }
    }
}
