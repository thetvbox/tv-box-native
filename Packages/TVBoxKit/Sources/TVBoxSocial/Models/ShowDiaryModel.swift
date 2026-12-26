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
    /// The viewer's own episodes of the show, to tell what they haven't reached yet; nil on their own diary.
    private var viewerWatched: Set<EpisodeKey>?
    /// The furthest of them, or the first episode before any.
    private var viewerFurthest = ShowDiaryModel.firstEpisode
    private static let firstEpisode = EpisodeKey(season: 1, episode: 1)

    @ObservationIgnored private let memberID: UUID
    @ObservationIgnored private let showID: Int
    @ObservationIgnored private let viewerID: UUID?
    @ObservationIgnored private let backends: ShowDiaryBackends

    /// `viewerID` is whoever is looking, so another member's diary can hold back what they haven't watched yet.
    public init(memberID: UUID, showID: Int, viewerID: UUID? = nil, backends: ShowDiaryBackends) {
        self.memberID = memberID
        self.showID = showID
        self.viewerID = viewerID == memberID ? nil : viewerID
        self.backends = backends
    }

    /// True for an episode past the furthest one the viewer has watched, whose name could give the story away.
    public func mightSpoil(_ episode: EpisodeWatched) -> Bool {
        guard let viewerWatched, !viewerWatched.contains(episode.key) else { return false }
        return episode.key > viewerFurthest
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
        let (memberID, showID, viewerID, backends) = (memberID, showID, viewerID, backends)
        do {
            async let rating = backends.ratings.fetchOne(userID: memberID, showID: showID)
            async let episodes = backends.watched.fetch(userID: memberID, showID: showID, limit: DataLimits.activityFetch)
            async let rewatches = backends.rewatches.fetch(userID: memberID, showID: showID)
            async let mine = Self.watchedKeys(of: viewerID, showID: showID, backends: backends)
            let read = try await (rating, episodes, rewatches, mine)
            self.rating = read.0
            self.episodes = Self.newestFirst(read.1)
            self.rewatches = read.2.sorted { $0.rewatchedAt > $1.rewatchedAt }
            viewerWatched = read.3
            viewerFurthest = read.3?.max() ?? Self.firstEpisode
            phase = .loaded
        } catch where DataError.isCancellation(error) {
            phase = .idle
        } catch {
            loadError = DataError.message(for: error)
            phase = .failed
        }
    }

    /// Which of the show's episodes the viewer has watched, or nil when nobody else is looking.
    private nonisolated static func watchedKeys(
        of viewerID: UUID?, showID: Int, backends: ShowDiaryBackends
    ) async throws -> Set<EpisodeKey>? {
        guard let viewerID else { return nil }
        return Set(try await backends.watched.fetch(userID: viewerID, showID: showID).map(\.key))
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
