import Foundation

/// A per-show watch rollup computed by the `episode_watched_show_summary` view.
public nonisolated struct ShowWatchSummary: Codable, Equatable, Sendable {
    public let userID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let watchedCount: Int
    public let totalEpisodes: Int?
    public let lastWatchedAt: Date
    public let lastWatchedAtUnknown: Bool
    public let runtimeMinutesSum: Int

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case watchedCount = "watched_count"
        case totalEpisodes = "total_episodes"
        case lastWatchedAt = "last_watched_at"
        case lastWatchedAtUnknown = "last_watched_at_unknown"
        case runtimeMinutesSum = "runtime_minutes_sum"
    }
}

/// A per-show rollup of "watched a while ago" episodes that have no real date.
public nonisolated struct UndatedShowWatchSummary: Codable, Equatable, Sendable {
    public let userID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let episodeCount: Int
    public let seasons: [Int]
    public let soleSeasonNumber: Int?
    public let soleEpisodeNumber: Int?
    public let addedAt: Date

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case episodeCount = "episode_count"
        case seasons
        case soleSeasonNumber = "sole_season_number"
        case soleEpisodeNumber = "sole_episode_number"
        case addedAt = "added_at"
    }
}
