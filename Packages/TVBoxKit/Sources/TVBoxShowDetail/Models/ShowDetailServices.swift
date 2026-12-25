import Foundation
import TVBoxData

/// What Show Detail reads from besides the member's own library: the catalog, scores, streaming, and the group's ratings and watches.
public nonisolated struct ShowDetailServices: Sendable {
    let catalog: ShowCatalog
    let tmdb: any TmdbService
    let omdb: any OmdbService
    let tomatoes: any RottenTomatoesPages
    let tvmaze: any TvmazeService
    let streaming: StreamingResolver
    let overrides: any StreamingOverrideBackend
    let showRatings: any ShowRowBackend<ShowRating>
    let seasonRatings: any SeasonRatingBackend
    let groupWatched: any WatchedBackend
    let guide: any StreamingGuideBackend
    let region: String
    let catchUp: any CatchUpWriter
    let now: @Sendable () -> Date

    public init(
        catalog: ShowCatalog,
        tmdb: any TmdbService,
        omdb: any OmdbService,
        tomatoes: any RottenTomatoesPages,
        tvmaze: any TvmazeService,
        streaming: StreamingResolver,
        overrides: any StreamingOverrideBackend,
        showRatings: any ShowRowBackend<ShowRating>,
        seasonRatings: any SeasonRatingBackend,
        groupWatched: any WatchedBackend,
        guide: any StreamingGuideBackend,
        region: String,
        catchUp: any CatchUpWriter = NoCatchUpWriter(),
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.catalog = catalog
        self.tmdb = tmdb
        self.omdb = omdb
        self.tomatoes = tomatoes
        self.tvmaze = tvmaze
        self.streaming = streaming
        self.overrides = overrides
        self.showRatings = showRatings
        self.seasonRatings = seasonRatings
        self.groupWatched = groupWatched
        self.guide = guide
        self.region = region
        self.catchUp = catchUp
        self.now = now
    }
}
