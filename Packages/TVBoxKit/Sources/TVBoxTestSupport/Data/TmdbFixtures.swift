import Foundation
import TVBoxData

public enum TmdbFixtures {
    public static let dramaGenre = 18
    private static let idStride = 1_000
    public static let usualRating = 8.0

    public static func decode<Value: Decodable>(_ type: Value.Type, _ fields: Any) -> Value {
        guard let data = try? JSONSerialization.data(withJSONObject: fields) else { preconditionFailure("Fixture is not valid JSON") }
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            preconditionFailure("Fixture does not decode as \(type): \(error)")
        }
    }

    /// A show as TMDB's lists hold it.
    public static func showSummary(
        _ id: Int,
        _ name: String = "Show",
        genres: [Int]? = [],
        poster: String? = "/poster.jpg",
        backdrop: String? = nil,
        firstAired: String? = "2022-01-01",
        language: String? = nil,
        country: String? = nil,
        score: Double = usualRating
    ) -> TmdbShowSummary {
        decode(TmdbShowSummary.self, [
            "id": id, "name": name, "poster_path": poster as Any? ?? NSNull(), "backdrop_path": backdrop as Any? ?? NSNull(),
            "first_air_date": firstAired as Any? ?? NSNull(), "vote_average": score, "genre_ids": genres as Any? ?? NSNull(),
            "original_language": language as Any? ?? NSNull(), "origin_country": country.map { [$0] } as Any? ?? NSNull()
        ])
    }

    public static func episode(
        season: Int = 1,
        number: Int,
        airDate: String?,
        runtime: Int? = 45,
        name: String? = nil,
        isFinale: Bool = false
    ) -> TmdbEpisode {
        decode(TmdbEpisode.self, [
            "id": season * idStride + number,
            "episode_number": number,
            "season_number": season,
            "name": name ?? "Episode \(number)",
            "overview": "",
            "still_path": NSNull(),
            "air_date": airDate as Any? ?? NSNull(),
            "runtime": runtime as Any? ?? NSNull(),
            "episode_type": isFinale ? "finale" : "standard"
        ])
    }

    public static func seasonDetail(
        season: Int = 1,
        episodes: [TmdbEpisode],
        id: Int? = nil,
        airDate: String? = nil
    ) -> TmdbSeasonDetail {
        let rows: [[String: Any]] = episodes.map { episode in
            [
                "id": episode.id, "episode_number": episode.episodeNumber, "season_number": episode.seasonNumber, "name": episode.name,
                "overview": episode.overview as Any? ?? NSNull(), "still_path": NSNull(), "air_date": episode.airDate as Any? ?? NSNull(),
                "runtime": episode.runtime as Any? ?? NSNull(), "episode_type": episode.isFinale ? "finale" : "standard"
            ]
        }
        return decode(TmdbSeasonDetail.self, [
            "id": id ?? season, "season_number": season, "name": "Season \(season)",
            "air_date": airDate as Any? ?? NSNull(), "episodes": rows
        ])
    }

    public static func seasonSummary(
        number: Int,
        episodes: Int,
        id: Int? = nil,
        name: String? = nil,
        airDate: String? = nil
    ) -> TmdbSeasonSummary {
        decode(TmdbSeasonSummary.self, [
            "id": id ?? number, "season_number": number, "name": name ?? "Season \(number)", "episode_count": episodes,
            "poster_path": NSNull(), "air_date": airDate as Any? ?? NSNull()
        ])
    }

    public static func showDetail(
        id: Int,
        name: String = "Show",
        seasons: [TmdbSeasonSummary] = [],
        imdbID: String? = "tt0000001",
        episodes: Int = 10,
        genres: [(id: Int, name: String)] = [],
        overview: String = "",
        status: String = "Returning Series",
        lastAiring: TmdbAiring? = nil,
        nextAiring: TmdbAiring? = nil
    ) -> TmdbShowDetail {
        let seasonRows: [[String: Any]] = seasons.map { season in
            [
                "id": season.id, "season_number": season.seasonNumber, "name": season.name, "episode_count": season.episodeCount,
                "poster_path": season.posterPath as Any? ?? NSNull(), "air_date": season.airDate as Any? ?? NSNull()
            ]
        }
        return decode(TmdbShowDetail.self, [
            "id": id, "name": name, "overview": overview, "poster_path": "/poster.jpg", "backdrop_path": NSNull(),
            "first_air_date": "2020-01-01", "genres": genres.map { ["id": $0.id, "name": $0.name] as [String: Any] },
            "number_of_seasons": seasons.count, "number_of_episodes": episodes,
            "status": status, "origin_country": ["US"], "original_language": "en", "seasons": seasonRows,
            "external_ids": ["imdb_id": imdbID as Any? ?? NSNull()],
            "last_episode_to_air": lastAiring.map(row) as Any? ?? NSNull(), "next_episode_to_air": nextAiring.map(row) as Any? ?? NSNull()
        ])
    }

    /// The episode TMDB says a show airs next, or aired last.
    public static func airing(season: Int, number: Int, on day: String?) -> TmdbAiring {
        decode(TmdbAiring.self, ["season_number": season, "episode_number": number, "air_date": day as Any? ?? NSNull()])
    }

    private static func row(_ airing: TmdbAiring) -> [String: Any] {
        [
            "season_number": airing.seasonNumber, "episode_number": airing.episodeNumber,
            "air_date": airing.airDate as Any? ?? NSNull()
        ]
    }

    public static func provider(_ id: Int, _ name: String, priority: Int = 1) -> [String: Any] {
        ["provider_id": id, "provider_name": name, "logo_path": "/\(id).jpg", "display_priority": priority]
    }

    public static func region(
        flatrate: [[String: Any]]? = nil,
        free: [[String: Any]]? = nil,
        ads: [[String: Any]]? = nil
    ) -> TmdbWatchProviderRegion {
        var fields: [String: Any] = [:]
        fields["flatrate"] = flatrate
        fields["free"] = free
        fields["ads"] = ads
        return decode(TmdbWatchProviderRegion.self, fields)
    }

    public static func watchProviders(showID: Int, regions: [String: [String: Any]]) -> TmdbWatchProviders {
        decode(TmdbWatchProviders.self, ["id": showID, "results": regions])
    }

    public static func person(
        _ id: Int, _ name: String, department: String = "Acting", votes: Int = 5_000, portrait: String? = "/face.jpg"
    ) -> TmdbPerson {
        decode(TmdbPerson.self, [
            "id": id, "name": name, "profile_path": portrait as Any? ?? NSNull(), "known_for_department": department,
            "known_for": [["id": 1, "vote_count": votes]]
        ])
    }

    /// One entry of someone's credits: a part when `character` is given, else a job.
    public static func credit(
        _ id: Int, _ name: String, character: String? = nil, job: String? = nil, episodes: Int = 10, votes: Int = 500,
        genres: [Int] = [dramaGenre]
    ) -> [String: Any] {
        [
            "id": id, "name": name, "poster_path": "/poster.jpg", "first_air_date": "2022-02-18", "vote_average": usualRating,
            "genre_ids": genres, "character": character as Any? ?? NSNull(),
            "job": job as Any? ?? NSNull(), "episode_count": episodes, "vote_count": votes
        ]
    }

    public static func credits(cast: [[String: Any]] = [], crew: [[String: Any]] = []) -> TmdbTVCredits {
        decode(TmdbTVCredits.self, ["cast": cast, "crew": crew])
    }

    public static func facts(
        keywords: [Int] = [], streamingOn provider: Int? = nil, status: String = "Returning Series", type: String = "Scripted",
        runtime: Int? = nil, creators: [TmdbPerson] = [], overview: String = ""
    ) -> TmdbShowFacts {
        let regions: [String: Any] = provider.map { ["US": ["flatrate": [Self.provider($0, "Service")]]] } ?? [:]
        return decode(TmdbShowFacts.self, [
            "status": status, "type": type, "overview": overview,
            "keywords": ["results": keywords.map { ["id": $0, "name": "k\($0)"] as [String: Any] }],
            "watch/providers": ["results": regions], "episode_run_time": runtime.map { [$0] } ?? [],
            "created_by": creators.map { ["id": $0.id, "name": $0.name] as [String: Any] }
        ])
    }
}
