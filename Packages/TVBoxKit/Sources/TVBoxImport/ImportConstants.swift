import Foundation

/// What the importers look for in another tracker's files.
nonisolated enum ImportConstants {
    /// TV Time's GDPR export marks a first watch of an episode with keys starting this way.
    static let tvTimeWatchPrefix = "watch-episode-"
    /// TV Time's bulk type for episodes filled in behind a later one, whose time is when the bulk happened, not when they were watched.
    static let tvTimeFilledIn = "fill-previous"
    static let tvTimeTrue = "true"
    /// Turns TV Time's UTC time without a zone into an ISO 8601 one.
    static let utcSuffix = "Z"
    static let secondsPerMinute = 60
    static let microsecondsPerSecond = 1_000_000.0
    static let traktEpisodeType = "episode"
    static let openingBrackets: Set<Character> = ["[", "{"]

    nonisolated enum TVTimeColumn {
        static let key = "key"
        static let showID = "s_id"
        static let showName = "series_name"
        static let season = "season_number"
        static let seasonFallback = "s_no"
        static let episode = "episode_number"
        static let episodeFallback = "ep_no"
        static let special = "is_special"
        static let updatedAt = "updated_at"
        static let createdAt = "created_at"
        static let runtime = "runtime"
        static let bulkType = "bulk_type"
        static let required = [key, showID, showName]
    }
}
