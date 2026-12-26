import Foundation

/// The facts about an episode that are stored when it is marked watched.
public nonisolated struct EpisodeInfo: Equatable, Sendable {
    public let key: EpisodeKey
    public let name: String?
    public let runtimeMinutes: Int?

    public init(key: EpisodeKey, name: String?, runtimeMinutes: Int?) {
        self.key = key
        self.name = name
        self.runtimeMinutes = runtimeMinutes
    }

    /// The facts TMDB gives about an episode.
    public init(_ episode: TmdbEpisode) {
        self.init(key: episode.key, name: episode.name, runtimeMinutes: episode.runtime)
    }
}

/// One episode a user has watched, with the date or an "unknown date" flag.
public nonisolated struct EpisodeWatched: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let userID: UUID
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let showTotalEpisodes: Int?
    public let seasonNumber: Int
    public let episodeNumber: Int
    public let episodeName: String?
    public let watchedAt: Date
    public let watchedAtUnknown: Bool
    public let runtimeMinutes: Int?
    public let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case showID = "show_id"
        case showName = "show_name"
        case showPosterPath = "show_poster_path"
        case showTotalEpisodes = "show_total_episodes"
        case seasonNumber = "season_number"
        case episodeNumber = "episode_number"
        case episodeName = "episode_name"
        case watchedAt = "watched_at"
        case watchedAtUnknown = "watched_at_unknown"
        case runtimeMinutes = "runtime_minutes"
        case createdAt = "created_at"
    }

    public var key: EpisodeKey {
        EpisodeKey(season: seasonNumber, episode: episodeNumber)
    }

    /// The day it was watched, or nil when nobody remembers.
    public var day: Date? {
        watchedAtUnknown ? nil : watchedAt
    }

    /// Stored as `watched_at` when the real date is not known.
    public static let unknownDate = Date(timeIntervalSince1970: 0)

    public static func draft(
        userID: UUID,
        show: ShowRef,
        totalEpisodes: Int?,
        episode: EpisodeInfo,
        at date: Date,
        dateUnknown: Bool = false
    ) -> EpisodeWatched {
        EpisodeWatched(
            id: UUID(),
            userID: userID,
            showID: show.id,
            showName: show.name,
            showPosterPath: show.posterPath,
            showTotalEpisodes: totalEpisodes,
            seasonNumber: episode.key.season,
            episodeNumber: episode.key.episode,
            episodeName: episode.name,
            watchedAt: dateUnknown ? unknownDate : date,
            watchedAtUnknown: dateUnknown,
            runtimeMinutes: episode.runtimeMinutes,
            createdAt: date
        )
    }
}
