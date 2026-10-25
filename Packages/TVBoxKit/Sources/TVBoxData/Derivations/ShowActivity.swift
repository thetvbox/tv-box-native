import Foundation

/// Everything a user has done with one show, merged from ratings, watched episodes, and status rows.
public nonisolated struct ShowActivity: Equatable, Sendable {
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public internal(set) var rating: Double?
    public internal(set) var ratedAt: Date?
    public internal(set) var watchedCount = 0
    public internal(set) var totalEpisodes: Int?
    public internal(set) var lastWatchedAt: Date?
    public internal(set) var lastWatchedAtUnknown = false
    public internal(set) var finished = false
    public internal(set) var finishedAt: Date?
    public internal(set) var finishedAtUnknown = false
    public internal(set) var started = false
    public internal(set) var startedAt: Date?
    public internal(set) var dismissed = false
    public internal(set) var dropped = false
    public internal(set) var droppedAt: Date?

    init(showID: Int, showName: String, showPosterPath: String?) {
        self.showID = showID
        self.showName = showName
        self.showPosterPath = showPosterPath
    }

    /// When the person last watched an episode, or else when they started the show.
    var latestProgressAt: Date? {
        lastWatchedAt ?? startedAt
    }

    /// Finished means every known episode is watched.
    mutating func refreshFinished() {
        finished = totalEpisodes.map { watchedCount >= $0 } ?? false
        finishedAt = finished ? lastWatchedAt : nil
        finishedAtUnknown = finished && lastWatchedAtUnknown
    }
}
