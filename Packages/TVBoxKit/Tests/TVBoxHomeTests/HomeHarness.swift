import Foundation
import Synchronization
import TVBoxData
import TVBoxHome
import TVBoxTestSupport

/// A Home model wired to fakes: Severance with a new episode out, The Bear part watched, and Shōgun that TMDB can't find.
@MainActor
final class HomeHarness {
    static let severance = 10
    static let bear = 20
    static let shogun = 30
    static let region = "US"
    static let today = DataFixtures.date("2026-06-01T12:00:00Z")

    let tmdb = FakeTmdbService()
    let watched = FakeWatchedBackend()
    let ratings = FakeShowRowBackend<ShowRating>()
    let watchlist = FakeShowRowBackend<WatchlistItem>()
    let lists = FakeListsBackend()
    let started = FakeShowRowBackend<ShowStarted>()
    let dismissed = FakeShowRowBackend<ShowDismissed>()
    let dropped = FakeShowRowBackend<ShowDropped>()
    let clock = Clock(now: HomeHarness.today)
    let userID = DataFixtures.userID
    lazy var library = UserLibrary(userID: userID, backends: LibraryBackends(
        watched: watched, ratings: ratings, watchlist: watchlist, started: started,
        dismissed: dismissed, dropped: dropped, rewatches: FakeRewatchBackend(), lists: lists, follows: FakeFollowsBackend()
    ))

    init() {
        tmdb.configure { answers in
            answers.details[Self.severance] = Self.severanceShow
            answers.details[Self.bear] = Self.bearShow
            answers.seasons[Self.severance] = [1: Self.severanceOne, 2: Self.severanceTwo]
            answers.seasons[Self.bear] = [1: Self.bearOne, 2: Self.bearTwo]
            answers.providers[Self.severance] = TmdbFixtures.watchProviders(showID: Self.severance, regions: [
                Self.region: ["flatrate": [TmdbFixtures.provider(350, "Apple TV+")]]
            ])
        }
        for number in 1...3 { watch(Self.severance, "Severance", season: 1, episode: number, at: "2026-05-30T20:00:00Z") }
        watch(Self.bear, "The Bear", season: 1, episode: 1, at: "2026-04-01T20:00:00Z")
        started.rows = [DataFixtures.started(show: Self.shogun, name: "Shōgun", at: "2026-03-01T00:00:00Z")]
        summarize()
    }

    func model() -> HomeModel {
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend())
        let clock = clock
        let services = HomeServices(
            catalog: catalog,
            tvmaze: FakeTvmazeService(),
            streaming: StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend()),
            region: Self.region,
            now: { clock.now },
            calendar: Self.calendar
        )
        return HomeModel(library: library, services: services)
    }

    func loadedModel() async -> HomeModel {
        let model = model()
        await model.load()
        return model
    }

    func watch(_ show: Int, _ name: String, season: Int, episode: Int, at date: String) {
        watched.episodes.append(DataFixtures.episode(show: show, name: name, season: season, episode: episode, at: date, total: 5))
    }

    /// Rolls the watched episodes up the way the database view does.
    func summarize() {
        let byShow = Dictionary(grouping: watched.episodes, by: \.showID)
        watched.summaries = byShow.values.compactMap { rows in
            rows.max { $0.watchedAt < $1.watchedAt }.map { latest in
                DataFixtures.showSummary(
                    show: latest.showID, name: latest.showName, watched: rows.count, total: latest.showTotalEpisodes,
                    lastWatchedAt: latest.watchedAt.ISO8601Format()
                )
            }
        }
    }

    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    static let severanceShow = TmdbFixtures.showDetail(
        id: severance,
        name: "Severance",
        seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 3), TmdbFixtures.seasonSummary(number: 2, episodes: 2)],
        episodes: 5
    )

    static let severanceOne = TmdbFixtures.seasonDetail(season: 1, episodes: (1...3).map {
        TmdbFixtures.episode(season: 1, number: $0, airDate: "2022-02-18")
    })

    static let severanceTwo = TmdbFixtures.seasonDetail(season: 2, episodes: [
        TmdbFixtures.episode(season: 2, number: 1, airDate: "2026-05-29"),
        TmdbFixtures.episode(season: 2, number: 2, airDate: "2026-06-20")
    ])

    static let bearShow = TmdbFixtures.showDetail(
        id: bear,
        name: "The Bear",
        seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 2), TmdbFixtures.seasonSummary(number: 2, episodes: 1)],
        episodes: 3
    )

    static let bearOne = TmdbFixtures.seasonDetail(season: 1, episodes: [
        TmdbFixtures.episode(season: 1, number: 1, airDate: "2022-06-23"),
        TmdbFixtures.episode(season: 1, number: 2, airDate: "2022-06-23")
    ])

    static let bearTwo = TmdbFixtures.seasonDetail(season: 2, episodes: [
        TmdbFixtures.episode(season: 2, number: 1, airDate: "2023-06-22")
    ])
}

/// A clock the tests move forward by hand.
final class Clock: Sendable {
    private let current: Mutex<Date>

    init(now: Date) {
        current = Mutex(now)
    }

    var now: Date {
        current.withLock { $0 }
    }

    func advance(by seconds: TimeInterval) {
        current.withLock { $0 += seconds }
    }
}
