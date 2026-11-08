import Foundation
import TVBoxCore
import TVBoxData
import TVBoxHome
import TVBoxSearch
import TVBoxShowDetail

/// The catalog, scores, streaming, and library backends every show screen reads from.
struct DataServices {
    let showDetail: ShowDetailServices
    let search: SearchServices
    let members: MemberCache
    /// Where small per-device choices, such as recent searches, are kept.
    let preferences: UserDefaults

    /// TMDB, OMDb, and TVmaze over the network with a disk cache, and the member's rows in Supabase.
    static func live(
        library: LibraryBackends,
        splits: any SeasonSplitBackend,
        overrides: any StreamingOverrideBackend,
        showRatings: any ShowRowBackend<ShowRating>,
        seasonRatings: any SeasonRatingBackend
    ) -> DataServices {
        let http = CachedHTTPClient(cache: .standard())
        let tmdb = TmdbClient(http: http, apiKey: Secrets.tmdbAPIKey)
        let tvmaze = TvmazeClient(http: http)
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: tvmaze, splits: splits)
        let streaming = StreamingResolver(tmdb: tmdb, overrides: overrides)
        let region = RegionResolver.current()
        let services = ShowDetailServices(
            catalog: catalog,
            tmdb: tmdb,
            omdb: OmdbClient(http: http, apiKey: Secrets.omdbAPIKey),
            tvmaze: tvmaze,
            streaming: streaming,
            overrides: overrides,
            showRatings: showRatings,
            seasonRatings: seasonRatings,
            region: region
        )
        let home = HomeServices(catalog: catalog, tvmaze: tvmaze, streaming: streaming, region: region)
        return DataServices(
            showDetail: services,
            search: SearchServices(tmdb: tmdb, streaming: streaming, region: region),
            members: MemberCache(backends: library, home: home),
            preferences: .standard
        )
    }

    /// The bundled catalog and in-memory rows, so UI tests never touch the network; `watching` starts partway through some shows.
    static func offline(scenario: UITestScenario, preferences: UserDefaults) -> DataServices {
        let tmdb = OfflineCatalog()
        let scores = OfflineScores()
        let overrides = OfflineStreamingOverrideBackend()
        let ratings = OfflineShowRowBackend<ShowRating>()
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: scores, splits: scores)
        let streaming = StreamingResolver(tmdb: tmdb, overrides: overrides)
        let services = ShowDetailServices(
            catalog: catalog,
            tmdb: tmdb,
            omdb: scores,
            tvmaze: scores,
            streaming: streaming,
            overrides: overrides,
            showRatings: ratings,
            seasonRatings: OfflineSeasonRatingBackend(),
            region: OfflineConstants.region
        )
        let home = HomeServices(catalog: catalog, tvmaze: scores, streaming: streaming, region: OfflineConstants.region)
        let library = offlineLibrary(ratings: ratings, seeded: scenario == .watching)
        return DataServices(
            showDetail: services,
            search: SearchServices(tmdb: tmdb, streaming: streaming, region: OfflineConstants.region),
            members: MemberCache(backends: library, home: home),
            preferences: preferences
        )
    }

    private static func offlineLibrary(ratings: OfflineShowRowBackend<ShowRating>, seeded: Bool) -> LibraryBackends {
        let userID = AppUser.sample().id
        let now = Date.now
        return LibraryBackends(
            watched: OfflineWatchedBackend(rows: seeded ? OfflineSeeds.watched(userID: userID, now: now) : []),
            ratings: ratings,
            watchlist: OfflineShowRowBackend<WatchlistItem>(rows: seeded ? OfflineSeeds.watchlist(userID: userID, now: now) : []),
            started: OfflineShowRowBackend<ShowStarted>(rows: seeded ? OfflineSeeds.started(userID: userID, now: now) : []),
            dismissed: OfflineShowRowBackend<ShowDismissed>(),
            dropped: OfflineShowRowBackend<ShowDropped>(),
            rewatches: OfflineRewatchBackend(),
            lists: OfflineListsBackend()
        )
    }
}

/// Keeps the signed-in member's library and Home alive across the app lock, and starts fresh ones when someone else signs in.
@MainActor
final class MemberCache {
    private let backends: LibraryBackends
    private let homeServices: HomeServices
    private var currentLibrary: UserLibrary?
    private var currentHome: HomeModel?

    init(backends: LibraryBackends, home: HomeServices) {
        self.backends = backends
        homeServices = home
    }

    func library(for userID: UUID) -> UserLibrary {
        if let currentLibrary, currentLibrary.userID == userID { return currentLibrary }
        let library = UserLibrary(userID: userID, backends: backends)
        currentLibrary = library
        currentHome = nil
        return library
    }

    func home(for userID: UUID) -> HomeModel {
        let library = library(for: userID)
        if let currentHome { return currentHome }
        let home = HomeModel(library: library, services: homeServices)
        currentHome = home
        return home
    }
}
