import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxSearch

/// A member, what they've watched, and what TMDB answers, for the picks tests.
@MainActor
struct PicksHarness {
    nonisolated static let now = DataFixtures.date("2026-06-01T12:00:00Z")
    static let crime = TmdbGenre(id: 80, name: "Crime")
    static let comedy = TmdbGenre(id: 35, name: "Comedy")
    static let news = TmdbGenre(id: 10_763, name: "News")

    let tmdb = FakeTmdbService()
    let ratings = FakeShowRowBackend<ShowRating>()
    let watchlist = FakeShowRowBackend<WatchlistItem>()
    let watched = FakeWatchedBackend()
    let dismissed = FakeShowRowBackend<ShowDismissed>()
    let dropped = FakeShowRowBackend<ShowDropped>()
    let defaults = UserDefaults(suiteName: "picks-\(UUID().uuidString)") ?? .standard

    var services: SearchServices {
        SearchServices(
            tmdb: tmdb, streaming: StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend()),
            guide: FakeStreamingGuideBackend(), region: "US"
        )
    }

    func library() -> UserLibrary {
        UserLibrary(userID: DataFixtures.userID, backends: LibraryBackends(
            watched: watched, ratings: ratings, watchlist: watchlist, started: FakeShowRowBackend<ShowStarted>(),
            dismissed: dismissed, dropped: dropped,
            rewatches: FakeRewatchBackend(), lists: FakeListsBackend(), follows: FakeFollowsBackend(),
            seasonRatings: FakeSeasonRatingBackend()
        ))
    }

    func model(_ library: UserLibrary? = nil) -> PicksModel {
        PicksModel(services: services, library: library ?? self.library(), defaults: defaults, now: { Self.now })
    }

    func sources(trending: [TmdbShowSummary] = [], charts: [ServiceChart] = []) -> PickSources {
        PickSources(
            trending: trending, charts: charts, genres: [Self.comedy, Self.crime, Self.news],
            services: [SearchFixtures.provider(8, "Netflix", priority: 1), SearchFixtures.provider(350, "Apple TV+", priority: 2)]
        )
    }

    /// A member who watches crime: The Wire a lot, and Friends a little.
    func watchCrime() {
        watched.summaries = [
            DataFixtures.showSummary(show: 1, name: "The Wire", watched: 20), DataFixtures.showSummary(show: 2, name: "Friends", watched: 1)
        ]
        tmdb.configure { answers in
            answers.details = [
                1: TmdbFixtures.showDetail(id: 1, name: "The Wire", genres: [(80, "Crime"), (18, "Drama")]),
                2: TmdbFixtures.showDetail(id: 2, name: "Friends", genres: [(35, "Comedy")])
            ]
        }
    }
}

/// A show as TMDB lists it, a new American crime show unless told otherwise.
func listed(
    _ id: Int, _ name: String, genres: [Int] = [80], began: String? = "2026-01-10", language: String = "en"
) -> TmdbShowSummary {
    TmdbFixtures.decode(TmdbShowSummary.self, [
        "id": id, "name": name, "poster_path": "/p.jpg", "first_air_date": began as Any? ?? NSNull(), "vote_average": 8,
        "genre_ids": genres, "original_language": language
    ])
}
