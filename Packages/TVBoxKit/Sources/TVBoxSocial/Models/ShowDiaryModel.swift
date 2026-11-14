import Foundation
import Observation
import TVBoxData

/// Where a member's history with one show is read from.
public nonisolated struct ShowDiaryBackends: Sendable {
    let ratings: any ShowRowBackend<ShowRating>
    let watched: any WatchedBackend
    let rewatches: any RewatchBackend

    public init(library: LibraryBackends) {
        ratings = library.ratings
        watched = library.watched
        rewatches = library.rewatches
    }
}

/// One member's history with one show: their rating, every episode they watched newest first, and their rewatches.
@MainActor
@Observable
public final class ShowDiaryModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    public private(set) var rating: ShowRating?
    public private(set) var episodes: [EpisodeWatched] = []
    public private(set) var rewatches: [ShowRewatch] = []

    @ObservationIgnored private let memberID: UUID
    @ObservationIgnored private let showID: Int
    @ObservationIgnored private let backends: ShowDiaryBackends

    public init(memberID: UUID, showID: Int, backends: ShowDiaryBackends) {
        self.memberID = memberID
        self.showID = showID
        self.backends = backends
    }

    /// Nothing watched, rated, or rewatched.
    public var isEmpty: Bool {
        rating == nil && episodes.isEmpty && rewatches.isEmpty
    }

    /// Reads the member's rating, episodes, and rewatches of the show the first time, or again after a failure.
    public func load() async {
        guard phase.needsLoad else { return }
        phase = .loading
        loadError = nil
        let (memberID, showID, backends) = (memberID, showID, backends)
        do {
            async let rating = backends.ratings.fetchOne(userID: memberID, showID: showID)
            async let episodes = backends.watched.fetch(userID: memberID, showID: showID, limit: DataLimits.activityFetch)
            async let rewatches = backends.rewatches.fetch(userID: memberID, showID: showID)
            let read = try await (rating, episodes, rewatches)
            self.rating = read.0
            self.episodes = Self.newestFirst(read.1)
            self.rewatches = read.2.sorted { $0.rewatchedAt > $1.rewatchedAt }
            phase = .loaded
        } catch {
            loadError = DataError.message(for: error)
            phase = .failed
        }
    }

    /// Dated episodes newest first, then the ones watched a while ago, latest episode first.
    private static func newestFirst(_ episodes: [EpisodeWatched]) -> [EpisodeWatched] {
        episodes.sorted { lhs, rhs in
            if lhs.watchedAtUnknown != rhs.watchedAtUnknown { return !lhs.watchedAtUnknown }
            if lhs.watchedAt != rhs.watchedAt, !lhs.watchedAtUnknown { return lhs.watchedAt > rhs.watchedAt }
            return lhs.key > rhs.key
        }
    }
}
