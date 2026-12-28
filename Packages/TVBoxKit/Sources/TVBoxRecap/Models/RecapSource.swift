import Foundation
import TVBoxData

/// The member's rows a recap is worked out from; watched rows without a known date are left out.
public nonisolated struct RecapSource: Sendable {
    let ratings: [ShowRating]
    let seasonRatings: [SeasonRating]
    let summaries: [ShowWatchSummary]
    let watched: [EpisodeWatched]
    let rewatches: [ShowRewatch]

    public init(
        ratings: [ShowRating],
        seasonRatings: [SeasonRating],
        summaries: [ShowWatchSummary],
        watched: [EpisodeWatched],
        rewatches: [ShowRewatch]
    ) {
        self.ratings = ratings
        self.seasonRatings = seasonRatings
        self.summaries = summaries
        self.watched = watched.filter { !$0.watchedAtUnknown }
        self.rewatches = rewatches
    }
}
