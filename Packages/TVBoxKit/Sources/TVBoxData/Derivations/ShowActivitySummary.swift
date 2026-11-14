import Foundation

/// Builds `ShowActivity` rows from a user's raw tracking rows.
public nonisolated enum ShowActivitySummary {
    /// Merges ratings, per-show watch totals, and optional started, dismissed, and dropped rows into one entry per show.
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
}
