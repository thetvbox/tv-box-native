import Foundation

/// Home's lists of shows in progress, worked out together: every card, those with an episode out, what airs soon, what's caught up.
public nonisolated struct HomeSections: Sendable {
    public let cards: [UpNextCard]
    public let continueWatching: [UpNextCard]
    public let upcoming: [UpcomingEpisode]
    public let waiting: [UpNextCard]
}
