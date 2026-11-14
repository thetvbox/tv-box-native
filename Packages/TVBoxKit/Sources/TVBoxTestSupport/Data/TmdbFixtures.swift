import Foundation
import TVBoxData

/// Ready-made TMDB answers, built by decoding the JSON the service sends.
public enum TmdbFixtures {
    private static let idStride = 1_000

    public static func decode<Value: Decodable>(_ type: Value.Type, _ fields: Any) -> Value {
        guard let data = try? JSONSerialization.data(withJSONObject: fields) else { preconditionFailure("Fixture is not valid JSON") }
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            preconditionFailure("Fixture does not decode as \(type): \(error)")
        }
    }

    public static func episode(season: Int = 1, number: Int, airDate: String?, runtime: Int? = 45, name: String? = nil) -> TmdbEpisode {
        decode(TmdbEpisode.self, [
            "id": season * idStride + number,
            "episode_number": number,
            "season_number": season,
            "name": name ?? "Episode \(number)",
            "overview": "",
            "still_path": NSNull(),
            "air_date": airDate as Any? ?? NSNull(),
            "runtime": runtime as Any? ?? NSNull()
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
                "runtime": episode.runtime as Any? ?? NSNull()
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
        genres: [(id: Int, name: String)] = []
    ) -> TmdbShowDetail {
        let seasonRows: [[String: Any]] = seasons.map { season in
            [
                "id": season.id, "season_number": season.seasonNumber, "name": season.name, "episode_count": season.episodeCount,
                "poster_path": NSNull(), "air_date": season.airDate as Any? ?? NSNull()
            ]
        }
        return decode(TmdbShowDetail.self, [
            "id": id, "name": name, "overview": "", "poster_path": "/poster.jpg", "backdrop_path": NSNull(),
            "first_air_date": "2020-01-01", "genres": genres.map { ["id": $0.id, "name": $0.name] as [String: Any] },
            "number_of_seasons": seasons.count, "number_of_episodes": episodes,
            "status": "Returning Series", "origin_country": ["US"], "original_language": "en", "seasons": seasonRows,
            "external_ids": ["imdb_id": imdbID as Any? ?? NSNull()]
        ])
    }

    public static func provider(_ id: Int, _ name: String, priority: Int = 1) -> [String: Any] {
        ["provider_id": id, "provider_name": name, "logo_path": "/\(id).jpg", "display_priority": priority]
    }

    public static func region(
        flatrate: [[String: Any]]? = nil,
        free: [[String: Any]]? = nil,
        ads: [[String: Any]]? = nil,
        rent: [[String: Any]]? = nil,
        buy: [[String: Any]]? = nil
    ) -> TmdbWatchProviderRegion {
        var fields: [String: Any] = ["link": NSNull()]
        fields["flatrate"] = flatrate
        fields["free"] = free
        fields["ads"] = ads
        fields["rent"] = rent
        fields["buy"] = buy
        return decode(TmdbWatchProviderRegion.self, fields)
    }

    public static func watchProviders(showID: Int, regions: [String: [String: Any]]) -> TmdbWatchProviders {
        decode(TmdbWatchProviders.self, ["id": showID, "results": regions])
    }
}
