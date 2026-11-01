import Foundation

/// Builds `ShowActivity` rows from a user's raw tracking rows.
public nonisolated enum ShowActivitySummary {
    /// Merges ratings, watched episodes, and optional started, dismissed, and dropped rows into one entry per show.
    public static func summarize(
        ratings: [ShowRating],
        watched: [EpisodeWatched],
        started: [ShowStarted] = [],
        dismissed: [ShowDismissed] = [],
        dropped: [ShowDropped] = []
    ) -> [ShowActivity] {
        var builder = ShowActivityBuilder()
        ratings.forEach { builder.add($0) }
        started.forEach { builder.add($0) }
        groupedByShow(watched).forEach { builder.addWatched($0) }
        dismissed.forEach { builder.markDismissed($0) }
        dropped.forEach { builder.markDropped($0) }
        return builder.entries
    }

    /// The same result built from pre-aggregated per-show totals instead of raw episode rows.
    public static func summarize(
        ratings: [ShowRating],
        summaries: [ShowWatchSummary],
        started: [ShowStarted] = [],
        dismissed: [ShowDismissed] = [],
        dropped: [ShowDropped] = []
    ) -> [ShowActivity] {
        var builder = ShowActivityBuilder()
        ratings.forEach { builder.add($0) }
        started.forEach { builder.add($0) }
        summaries.forEach { builder.add($0) }
        dismissed.forEach { builder.markDismissed($0) }
        dropped.forEach { builder.markDropped($0) }
        return builder.entries
    }

    /// Watched rows grouped by show, in the order each show first appears.
    private static func groupedByShow(_ rows: [EpisodeWatched]) -> [[EpisodeWatched]] {
        let grouped = Dictionary(grouping: rows, by: \.showID)
        var seen = Set<Int>()
        return rows.compactMap { seen.insert($0.showID).inserted ? grouped[$0.showID] : nil }
    }
}
