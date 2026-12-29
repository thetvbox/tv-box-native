import Foundation

/// Home's lists of shows in progress, worked out together: every card, those with an episode out, what airs soon, what's caught up.
public nonisolated struct HomeSections: Sendable {
    public let cards: [UpNextCard]
    public let continueWatching: [UpNextCard]
    public let upcoming: [UpcomingEpisode]
    /// The cards of the shows in `upcoming`, some finished until their new season airs and so in no other list.
    public let airingCards: [UpNextCard]
    public let waiting: [UpNextCard]

    /// What airs soon by the day it airs, soonest first.
    public var airingDays: [AiringDay] {
        Dictionary(grouping: upcoming, by: \.day)
            .map { AiringDay(day: $0.key, episodes: $0.value) }
            .sorted { $0.day < $1.day }
    }
}
