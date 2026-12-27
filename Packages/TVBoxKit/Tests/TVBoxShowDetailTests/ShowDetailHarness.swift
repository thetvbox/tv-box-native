import Foundation
import TVBoxCore
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
final class ShowDetailHarness {
    static let showID = 7
    static let region = "US"
    static let today = DataFixtures.date("2026-06-01T12:00:00Z")

    let tmdb = FakeTmdbService()
    let tvmaze: FakeTvmazeService
    let trakt: FakeTraktService
    let watched = FakeWatchedBackend()
    let ratings = FakeShowRowBackend<ShowRating>()
    let watchlist = FakeShowRowBackend<WatchlistItem>()
    let started = FakeShowRowBackend<ShowStarted>()
    let dismissed = FakeShowRowBackend<ShowDismissed>()
    let dropped = FakeShowRowBackend<ShowDropped>()
    let rewatches = FakeRewatchBackend()
    let lists = FakeListsBackend()
    let overrides = FakeStreamingOverrideBackend()
    let seasonRatings = FakeSeasonRatingBackend()
    let splits = FakeSeasonSplitBackend()
    let guide = FakeStreamingGuideBackend(links: [
        ShowDetailHarness.showID: [
            WatchLink(service: "prime", name: "Prime Video", link: URL(filePath: "/prime/severance")),
            WatchLink(
                service: "apple",
                name: "Apple TV",
                link: URL(filePath: "/apple/severance"),
                videoLink: URL(string: "https://tv.apple.com/episode/1")
            )
        ]
    ])
    let user = AppUser.sample()
    /// The member follows Ada, whose ratings and watches a show's page may name.
    let follows = FakeFollowsBackend(follows: [DataFixtures.follow(follower: AppUser.sample().id, followed: DataFixtures.otherUserID)])
    lazy var library = UserLibrary(userID: user.id, backends: .fakes(
        watched: watched, ratings: ratings, watchlist: watchlist, started: started, dismissed: dismissed, dropped: dropped,
        rewatches: rewatches, lists: lists, follows: follows, seasonRatings: seasonRatings
    ))

    init(
        corrections: [EpisodeKey: String] = [:], scores: ExternalRatings? = nil, streamerSeasonSizes: [Int]? = nil
    ) {
        tvmaze = FakeTvmazeService(corrections: corrections, seasonSizes: streamerSeasonSizes)
        trakt = FakeTraktService(scores: scores)
        tmdb.configure { answers in
            answers.details[Self.showID] = Self.show
            answers.seasons[Self.showID] = [1: Self.seasonOne, 2: Self.seasonTwo]
            answers.providers[Self.showID] = Self.providers
            answers.providerList = Self.providerList
        }
    }

    /// Kept between models, as the app keeps one, so a second page knows what the first read.
    lazy var catalog = ShowCatalog(tmdb: tmdb, tvmaze: tvmaze, splits: splits)

    /// Kept between models too, so a second page opens with the scores and ratings the first read.
    lazy var scoreBook = ScoreBook(trakt: trakt)
    lazy var groupRatings = GroupRatingsBook(shows: ratings, seasons: seasonRatings)

    func model(
        now: Date = ShowDetailHarness.today, catchUp: any CatchUpWriter = NoCatchUpWriter(), provider: ResolvedProvider? = nil
    ) -> ShowDetailModel {
        let services = ShowDetailServices(
            catalog: catalog,
            tmdb: tmdb,
            scores: scoreBook,
            tvmaze: tvmaze,
            streaming: StreamingResolver(tmdb: tmdb, overrides: overrides),
            overrides: overrides,
            groupRatings: groupRatings,
            groupWatched: watched,
            guide: guide,
            region: Self.region,
            catchUp: catchUp,
            now: { now }
        )
        return ShowDetailModel(showID: Self.showID, user: user, library: library, services: services, provider: provider)
    }

    func loadedModel() async -> ShowDetailModel {
        let model = model()
        await model.load()
        return model
    }

    func follow(_ memberID: UUID) {
        follows.follows.append(DataFixtures.follow(follower: user.id, followed: memberID))
    }

    func watch(season: Int, episode: Int) {
        watched.episodes.append(DataFixtures.episode(user: user.id, show: Self.showID, season: season, episode: episode, total: 5))
    }

    static let show = TmdbFixtures.showDetail(
        id: showID,
        name: "Severance",
        seasons: [
            TmdbFixtures.seasonSummary(number: 0, episodes: 2, name: "Specials"),
            TmdbFixtures.seasonSummary(number: 1, episodes: 3),
            TmdbFixtures.seasonSummary(number: 2, episodes: 2, airDate: "2025-01-17"),
            TmdbFixtures.seasonSummary(number: 3, episodes: 0)
        ],
        imdbID: "tt11280740",
        episodes: 5
    )

    static let seasonOne = TmdbFixtures.seasonDetail(season: 1, episodes: [
        TmdbFixtures.episode(season: 1, number: 1, airDate: "2022-02-18"),
        TmdbFixtures.episode(season: 1, number: 2, airDate: "2022-02-18"),
        TmdbFixtures.episode(season: 1, number: 3, airDate: nil)
    ])

    static let seasonTwo = TmdbFixtures.seasonDetail(season: 2, episodes: [
        TmdbFixtures.episode(season: 2, number: 1, airDate: "2025-01-17"),
        TmdbFixtures.episode(season: 2, number: 2, airDate: "2027-01-24")
    ])

    static let providers = TmdbFixtures.decode(TmdbWatchProviders.self, [
        "id": showID,
        "results": [region: ["flatrate": [
            ["provider_id": 350, "provider_name": "Apple TV+", "logo_path": "/apple.png", "display_priority": 1]
        ]]]
    ])

    static let providerList = [
        TmdbFixtures.decode(TmdbProviderListItem.self, [
            "provider_id": 8, "provider_name": "Netflix", "logo_path": "/netflix.png",
            "display_priority": 9, "display_priorities": [region: 3]
        ]),
        TmdbFixtures.decode(TmdbProviderListItem.self, [
            "provider_id": 350, "provider_name": "Apple TV+", "logo_path": "/apple.png",
            "display_priority": 1, "display_priorities": [String: Int]()
        ])
    ]
}
