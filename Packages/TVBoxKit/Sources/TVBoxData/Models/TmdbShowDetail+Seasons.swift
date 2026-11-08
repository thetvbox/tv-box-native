import Foundation

public nonisolated extension TmdbShowDetail {
    /// The seasons the app tracks, without specials or empty seasons, in order.
    var trackedSeasons: [TmdbSeasonSummary] {
        seasons
            .filter { $0.seasonNumber > DataLimits.specialsSeason && $0.episodeCount > 0 }
            .sorted { $0.seasonNumber < $1.seasonNumber }
    }
}
