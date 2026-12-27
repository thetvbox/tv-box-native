import Foundation
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxHome
import TVBoxProfile
import TVBoxSearch
import TVBoxShowDetail

/// The catalog, scores, streaming, and library backends every show screen reads from.
struct DataServices {
    /// Apple Intelligence's writer from iOS 26; before it, no catch-up is offered.
    private static func onDeviceCatchUp() -> any CatchUpWriter {
        guard #available(iOS 26, *) else { return NoCatchUpWriter() }
        return OnDeviceCatchUpWriter()
    }

    let showDetail: ShowDetailServices
    let search: SearchServices
    /// Each service's charts and the links that open a show in its app.
    let guide: any StreamingGuideBackend
    /// The member's region, such as "US", for what streams where.
    let region: String
    let members: MemberCache
    /// Where small per-device choices, such as recent searches, are kept.
    let preferences: UserDefaults
    /// Apple Intelligence reading the searches the app can't place by itself; nil where the device doesn't have it.
    let interpreter: (any SearchInterpreter)?

    /// TMDB, Trakt, and TVmaze over the network with a disk cache, and the member's rows in Supabase.
    static func live(library: LibraryBackends, shared: SharedBackends) -> DataServices {
        let cache = ExpiringDiskCache.standard()
        Task(priority: .utility) { await cache.prune() }
        let http = CachedHTTPClient(cache: cache)
        let tmdb = TmdbClient(http: http, apiKey: Secrets.tmdbAPIKey)
        let tvmaze = TvmazeClient(http: http)
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: tvmaze, splits: shared.splits)
        let streaming = StreamingResolver(tmdb: tmdb, overrides: shared.overrides)
        let region = RegionResolver.current()
        let scores = ScoreBook(trakt: TraktClient(http: http, clientID: Secrets.traktClientID))
        let groupRatings = GroupRatingsBook(shows: library.ratings, seasons: library.seasonRatings)
        let services = ShowDetailServices(
            catalog: catalog,
            tmdb: tmdb,
            scores: scores,
            tvmaze: tvmaze,
            streaming: streaming,
            overrides: shared.overrides,
            groupRatings: groupRatings,
            groupWatched: library.watched,
            guide: shared.guide,
            region: region,
            catchUp: Self.onDeviceCatchUp()
        )
        let home = HomeServices(
            catalog: catalog, tvmaze: tvmaze, streaming: streaming, scores: scores, groupRatings: groupRatings, region: region
        )
        let profile = ProfileServices(watched: library.watched, catalog: catalog, streaming: streaming, region: region)
        let activity = ActivityServices(
            library: library, members: shared.members, changes: shared.groupChanges, catalog: catalog,
            reactions: shared.reactions
        )
        let members = MemberServices(
            home: home, profile: profile, activity: activity, members: shared.members, safety: shared.safety, privacy: shared.privacy,
            popular: shared.popular, streaming: streaming, region: region, catalog: catalog, tmdb: tmdb, readsWithIntelligence: true
        )
        return DataServices(
            showDetail: services,
            search: SearchServices(tmdb: tmdb, streaming: streaming, guide: shared.guide, region: region),
            guide: shared.guide,
            region: region,
            members: MemberCache(backends: library, services: members, preferences: .standard, snapshots: .standard()),
            preferences: .standard,
            interpreter: SearchIntelligence.onDevice
        )
    }
}

/// Everyone's shared rows that show screens read beside the member's own library.
struct SharedBackends {
    let splits: any SeasonSplitBackend
    let overrides: any StreamingOverrideBackend
    let members: any MembersBackend
    let groupChanges: any GroupChangesBackend
    let guide: any StreamingGuideBackend
    let safety: any MemberSafetyBackend
    let reactions: any ReactionsBackend
    let privacy: any PrivacyBackend
    let popular: any PopularShowsBackend
}

/// What the per-member screens read from besides the member's library.
struct MemberServices {
    let home: HomeServices
    let profile: ProfileServices
    let activity: ActivityServices
    let members: any MembersBackend
    let safety: any MemberSafetyBackend
    let privacy: any PrivacyBackend
    /// What TV Box as a whole is watching.
    let popular: any PopularShowsBackend
    let streaming: StreamingResolver
    let region: String
    let catalog: ShowCatalog
    /// TMDB itself, for finding the shows in another tracker's history.
    let tmdb: any TmdbService
    /// Whether imports read with Apple Intelligence; never offline, so UI tests read the same way every time.
    var readsWithIntelligence = false
}
