import Foundation

public nonisolated struct TmdbGenre: Decodable, Equatable, Hashable, Sendable {
    public let id: Int
    public let name: String

    public init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}

/// One of TMDB's tags for what a show is about, such as "horror" or "time travel".
public nonisolated struct TmdbKeyword: Decodable, Equatable, Hashable, Sendable {
    public let id: Int
    public let name: String
}

public nonisolated struct TmdbShowSummary: Decodable, Identifiable, Equatable, Sendable {
    public let id: Int
    public let name: String
    public let posterPath: String?
    public let firstAirDate: String?
    public let voteAverage: Double
    public let genreIDs: [Int]?
    /// The wide artwork; TMDB leaves it out of some lists.
    public let backdropPath: String?
    public let originCountry: [String]?
    public let originalLanguage: String?

    enum CodingKeys: String, CodingKey {
        case id, name
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case originCountry = "origin_country"
        case originalLanguage = "original_language"
        case firstAirDate = "first_air_date"
        case voteAverage = "vote_average"
        case genreIDs = "genre_ids"
    }

    public var ref: ShowRef {
        ShowRef(id: id, name: name, posterPath: posterPath)
    }

    /// The year it began, when TMDB knows it.
    public var firstYear: Int? {
        AirDates.year(of: firstAirDate)
    }
}

public nonisolated extension TmdbShowSummary {
    /// A show known only by its name and poster, as lists and posters use it.
    init(_ show: ShowRef) {
        self.init(
            id: show.id, name: show.name, posterPath: show.posterPath, firstAirDate: nil, voteAverage: 0, genreIDs: nil,
            backdropPath: nil, originCountry: nil, originalLanguage: nil
        )
    }

    /// A show's details as lists and posters use them, for a show known only by its id, such as one on a service's chart.
    init(_ detail: TmdbShowDetail) {
        self.init(
            id: detail.id,
            name: detail.name,
            posterPath: detail.posterPath,
            firstAirDate: detail.firstAirDate,
            voteAverage: 0,
            genreIDs: detail.genres.map(\.id),
            backdropPath: detail.backdropPath,
            originCountry: detail.originCountry,
            originalLanguage: detail.originalLanguage
        )
    }
}

public nonisolated struct TmdbSeasonSummary: Decodable, Identifiable, Equatable, Sendable {
    public let id: Int
    public let seasonNumber: Int
    public let name: String
    public let episodeCount: Int
    public let posterPath: String?
    public let airDate: String?

    enum CodingKeys: String, CodingKey {
        case id, name
        case seasonNumber = "season_number"
        case episodeCount = "episode_count"
        case posterPath = "poster_path"
        case airDate = "air_date"
    }

    /// Extras TMDB keeps apart from the show's own seasons.
    public var isSpecials: Bool {
        seasonNumber == DataLimits.specialsSeason
    }
}

public nonisolated struct TmdbExternalIDs: Decodable, Equatable, Sendable {
    public let imdbID: String?
    public let tvdbID: Int?

    enum CodingKeys: String, CodingKey {
        case imdbID = "imdb_id"
        case tvdbID = "tvdb_id"
    }
}

/// What TMDB knows by another site's id; only its shows matter here.
nonisolated struct TmdbFindResults: Decodable, Sendable {
    let tvResults: [TmdbShowSummary]

    enum CodingKeys: String, CodingKey {
        case tvResults = "tv_results"
    }
}

/// The episode TMDB says a show aired last, or airs next.
public nonisolated struct TmdbAiring: Decodable, Equatable, Sendable {
    public let seasonNumber: Int
    public let episodeNumber: Int
    public let airDate: String?

    enum CodingKeys: String, CodingKey {
        case seasonNumber = "season_number"
        case episodeNumber = "episode_number"
        case airDate = "air_date"
    }
}

public nonisolated struct TmdbShowDetail: Decodable, Identifiable, Equatable, Sendable {
    public let id: Int
    public let name: String
    public let overview: String?
    public let posterPath: String?
    public let backdropPath: String?
    public let firstAirDate: String?
    public let genres: [TmdbGenre]
    public let numberOfSeasons: Int
    public let numberOfEpisodes: Int?
    public let status: String?
    public let originCountry: [String]
    public let originalLanguage: String?
    public let seasons: [TmdbSeasonSummary]
    public let externalIDs: TmdbExternalIDs?
    public let lastAiring: TmdbAiring?
    public let nextAiring: TmdbAiring?

    enum CodingKeys: String, CodingKey {
        case id, name, overview, genres, status, seasons
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case firstAirDate = "first_air_date"
        case numberOfSeasons = "number_of_seasons"
        case numberOfEpisodes = "number_of_episodes"
        case originCountry = "origin_country"
        case originalLanguage = "original_language"
        case externalIDs = "external_ids"
        case lastAiring = "last_episode_to_air"
        case nextAiring = "next_episode_to_air"
    }

    /// No more of it is coming, as against a show between seasons.
    public var hasEnded: Bool {
        status.map(TmdbAPI.endedNames.contains) ?? false
    }

    /// The year it began, when TMDB knows it.
    public var firstYear: Int? {
        AirDates.year(of: firstAirDate)
    }

    public var ref: ShowRef {
        ShowRef(id: id, name: name, posterPath: posterPath)
    }
}

public nonisolated struct TmdbEpisode: Decodable, Identifiable, Hashable, Sendable {
    public let id: Int
    public let episodeNumber: Int
    public let seasonNumber: Int
    public let name: String
    public let overview: String?
    public let stillPath: String?
    public let airDate: String?
    public let runtime: Int?
    let type: String?

    enum CodingKeys: String, CodingKey {
        case id, name, overview, runtime
        case type = "episode_type"
        case episodeNumber = "episode_number"
        case seasonNumber = "season_number"
        case stillPath = "still_path"
        case airDate = "air_date"
    }

    public var key: EpisodeKey {
        EpisodeKey(season: seasonNumber, episode: episodeNumber)
    }

    /// TMDB says its season ends with it.
    public var isFinale: Bool { type == Self.finale }

    private static let finale = "finale"
}

public nonisolated struct TmdbSeasonDetail: Decodable, Identifiable, Equatable, Sendable {
    public let id: Int
    public let seasonNumber: Int
    public let name: String
    public let airDate: String?
    public let episodes: [TmdbEpisode]

    enum CodingKeys: String, CodingKey {
        case id, name, episodes
        case seasonNumber = "season_number"
        case airDate = "air_date"
    }
}

public nonisolated struct TmdbWatchProvider: Decodable, Equatable, Sendable {
    public let providerID: Int
    public let providerName: String
    public let logoPath: String?
    public let displayPriority: Int

    enum CodingKeys: String, CodingKey {
        case providerID = "provider_id"
        case providerName = "provider_name"
        case logoPath = "logo_path"
        case displayPriority = "display_priority"
    }
}

public nonisolated struct TmdbWatchProviderRegion: Decodable, Equatable, Sendable {
    public let flatrate: [TmdbWatchProvider]?
    public let free: [TmdbWatchProvider]?
    public let ads: [TmdbWatchProvider]?
}

public nonisolated struct TmdbWatchProviders: Decodable, Equatable, Sendable {
    public let id: Int
    public let results: [String: TmdbWatchProviderRegion]
}

public nonisolated struct TmdbProviderListItem: Decodable, Equatable, Sendable {
    public let providerID: Int
    public let providerName: String
    public let logoPath: String?
    public let displayPriority: Int
    public let displayPriorities: [String: Int]

    enum CodingKeys: String, CodingKey {
        case providerID = "provider_id"
        case providerName = "provider_name"
        case logoPath = "logo_path"
        case displayPriority = "display_priority"
        case displayPriorities = "display_priorities"
    }

    /// The provider's display priority in a region, falling back to its global priority.
    public func priority(in region: String) -> Int {
        displayPriorities[region] ?? displayPriority
    }
}
