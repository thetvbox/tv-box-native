import Foundation
import Observation
import TVBoxData

/// Which of the people followed have watched one episode, and when, newest first.
@MainActor
@Observable
public final class EpisodeGroupModel {
    public private(set) var watches: [GroupWatch] = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    @ObservationIgnored private let showID: Int
    @ObservationIgnored private let episode: EpisodeKey
    @ObservationIgnored private let follows: FollowStore
    @ObservationIgnored private let backend: any WatchedBackend

    init(showID: Int, episode: EpisodeKey, follows: FollowStore, backend: any WatchedBackend) {
        self.showID = showID
        self.episode = episode
        self.follows = follows
        self.backend = backend
    }

    /// Reads the episode's watches, keeping those of people followed.
    public func load() async {
        phase = .loading
        errorMessage = nil
        do {
            let rows = try await backend.fetchEpisodeAllUsers(showID: showID, episode: episode)
            if follows.phase.needsLoad { await follows.load() }
            watches = rows.filter { follows.isFollowing($0.row.userID) }.map(GroupWatch.init).sorted()
            phase = .loaded
        } catch {
            errorMessage = DataError.message(for: error)
            phase = .failed
        }
    }
}

/// One member's watch of an episode: who, and the day, or nil when they didn't note it.
public nonisolated struct GroupWatch: Identifiable, Equatable, Comparable, Sendable {
    public let id: UUID
    public let username: String
    public let watchedAt: Date?

    init(_ watch: WithUser<EpisodeWatched>) {
        id = watch.row.userID
        username = watch.username ?? String(localized: "Someone", bundle: .module)
        watchedAt = watch.row.day
    }

    /// Dated watches first, newest first, then the undated ones by name.
    public static func < (lhs: GroupWatch, rhs: GroupWatch) -> Bool {
        switch (lhs.watchedAt, rhs.watchedAt) {
        case let (left?, right?): left > right
        case (.some, nil): true
        case (nil, .some): false
        case (nil, nil): lhs.username < rhs.username
        }
    }
}
