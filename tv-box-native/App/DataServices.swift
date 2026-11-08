import Foundation
import TVBoxData
import TVBoxShowDetail

/// The catalog, scores, streaming, and library backends every show screen reads from.
struct DataServices {
    let tmdb: any TmdbService
    let showDetail: ShowDetailServices
    let libraries: LibraryCache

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
        let services = ShowDetailServices(
            catalog: ShowCatalog(tmdb: tmdb, tvmaze: tvmaze, splits: splits),
            tmdb: tmdb,
            omdb: OmdbClient(http: http, apiKey: Secrets.omdbAPIKey),
            tvmaze: tvmaze,
            streaming: StreamingResolver(tmdb: tmdb, overrides: overrides),
            overrides: overrides,
            showRatings: showRatings,
            seasonRatings: seasonRatings,
            region: RegionResolver.current()
        )
        return DataServices(tmdb: tmdb, showDetail: services, libraries: LibraryCache(backends: library))
    }

    /// The bundled catalog and in-memory rows, so UI tests never touch the network.
    static func offline() -> DataServices {
        let tmdb = OfflineCatalog()
        let scores = OfflineScores()
        let overrides = OfflineStreamingOverrideBackend()
        let ratings = OfflineShowRowBackend<ShowRating>()
        let services = ShowDetailServices(
            catalog: ShowCatalog(tmdb: tmdb, tvmaze: scores, splits: scores),
            tmdb: tmdb,
            omdb: scores,
            tvmaze: scores,
            streaming: StreamingResolver(tmdb: tmdb, overrides: overrides),
            overrides: overrides,
            showRatings: ratings,
            seasonRatings: OfflineSeasonRatingBackend(),
            region: OfflineConstants.region
        )
        let library = LibraryBackends(
            watched: OfflineWatchedBackend(),
            ratings: ratings,
            watchlist: OfflineShowRowBackend<WatchlistItem>(),
            started: OfflineShowRowBackend<ShowStarted>(),
            dismissed: OfflineShowRowBackend<ShowDismissed>(),
            dropped: OfflineShowRowBackend<ShowDropped>(),
            rewatches: OfflineRewatchBackend(),
            lists: OfflineListsBackend()
        )
        return DataServices(tmdb: tmdb, showDetail: services, libraries: LibraryCache(backends: library))
    }
}

/// Keeps the signed-in member's library alive across the app lock, and starts a fresh one when someone else signs in.
@MainActor
final class LibraryCache {
    private let backends: LibraryBackends
    private var current: UserLibrary?

    init(backends: LibraryBackends) {
        self.backends = backends
    }

    func library(for userID: UUID) -> UserLibrary {
        if let current, current.userID == userID { return current }
        let library = UserLibrary(userID: userID, backends: backends)
        current = library
        return library
    }
}
