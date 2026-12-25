import Foundation
import TVBoxData
import TVBoxSearch
import TVBoxTestSupport

enum SearchFixtures {
    static func show(_ id: Int, _ name: String, genres: [Int]?, poster: String? = "/poster.jpg") -> TmdbShowSummary {
        TmdbFixtures.decode(TmdbShowSummary.self, [
            "id": id, "name": name, "poster_path": poster as Any? ?? NSNull(), "first_air_date": "2022-02-18",
            "vote_average": 8.4, "genre_ids": genres as Any? ?? NSNull()
        ])
    }

    static func genre(_ id: Int, _ name: String) -> TmdbGenre {
        TmdbFixtures.decode(TmdbGenre.self, ["id": id, "name": name])
    }

    static func provider(_ id: Int, _ name: String, priority: Int, regional: Int? = nil) -> TmdbProviderListItem {
        let priorities: [String: Int] = regional.map { ["US": $0] } ?? [:]
        return TmdbFixtures.decode(TmdbProviderListItem.self, [
            "provider_id": id, "provider_name": name, "logo_path": NSNull(), "display_priority": priority,
            "display_priorities": priorities
        ])
    }

    static func streaming(show id: Int, on provider: [String: Any]) -> TmdbWatchProviders {
        TmdbFixtures.watchProviders(showID: id, regions: ["US": ["flatrate": [provider]]])
    }

    @MainActor
    static func model(
        tmdb: FakeTmdbService,
        guide: FakeStreamingGuideBackend = FakeStreamingGuideBackend(),
        interpreter: (any SearchInterpreter)? = nil,
        sleep: @escaping SearchModel.Sleeper = { _ in }
    ) -> SearchModel {
        let streaming = StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend())
        let services = SearchServices(tmdb: tmdb, streaming: streaming, guide: guide, region: "US")
        let defaults = UserDefaults(suiteName: "search-\(UUID().uuidString)") ?? .standard
        let recents = RecentSearches(defaults: defaults, userID: UUID())
        return SearchModel(services: services, recents: recents, interpreter: interpreter, pause: .zero, sleep: sleep)
    }
}
