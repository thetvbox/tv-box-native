import Foundation
import TVBoxData

public enum ActivityFixtures {
    public static func summarize(
        ratings: [ShowRating],
        watched: [EpisodeWatched],
        started: [ShowStarted] = [],
        dismissed: [ShowDismissed] = [],
        dropped: [ShowDropped] = []
    ) -> [ShowActivity] {
        ShowActivitySummary.summarize(
            ratings: ratings, summaries: summaries(watched), started: started, dismissed: dismissed, dropped: dropped
        )
    }

    public static func summaries(_ watched: [EpisodeWatched]) -> [ShowWatchSummary] {
        let grouped = Dictionary(grouping: watched, by: \.showID)
        var seen = Set<Int>()
        let shows = watched.compactMap { seen.insert($0.showID).inserted ? grouped[$0.showID] : nil }
        return shows.compactMap { ShowWatchSummary(episodes: $0) }
    }
}
