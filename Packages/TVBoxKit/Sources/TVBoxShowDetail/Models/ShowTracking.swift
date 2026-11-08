import Foundation

/// Where a member is with a show, worked out from their progress and the statuses they set.
public nonisolated struct ShowTracking: Equatable, Sendable {
    public let totalEpisodes: Int?
    public let watchedCount: Int
    public let isStarted: Bool
    public let isDismissed: Bool
    public let isDropped: Bool

    public init(totalEpisodes: Int?, watchedCount: Int, isStarted: Bool, isDismissed: Bool, isDropped: Bool) {
        self.totalEpisodes = totalEpisodes
        self.watchedCount = watchedCount
        self.isStarted = isStarted
        self.isDismissed = isDismissed
        self.isDropped = isDropped
    }

    /// Every episode of the show has been watched.
    public var isFinished: Bool {
        guard let totalEpisodes, totalEpisodes > 0 else { return false }
        return watchedCount >= totalEpisodes
    }

    /// The show belongs in Now Watching on Home.
    public var isNowWatching: Bool {
        (isStarted || watchedCount > 0) && !isDismissed && !isDropped && !isFinished
    }

    /// The show can be started, hidden from Now Watching, or put back.
    public var canTrackNowWatching: Bool {
        (totalEpisodes ?? 0) > 0 && !isFinished
    }

    /// The show can be dropped, or picked up again after being dropped.
    public var canDrop: Bool {
        canTrackNowWatching && (isStarted || watchedCount > 0 || isDropped)
    }
}
