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

    /// Everything the screens read, for one library: the signed-in member's, or the empty one of someone looking around.
    init(library: LibraryBackends, shared: SharedBackends, sources: ShowSources, snapshots: LibrarySnapshotStore, gate: AccountGate) {
        let region = sources.region
        let catalog = ShowCatalog(tmdb: sources.tmdb, tvmaze: sources.tvmaze, splits: shared.splits)
        let streaming = StreamingResolver(tmdb: sources.tmdb, overrides: shared.overrides)
        let groupRatings = GroupRatingsBook(shows: library.ratings, seasons: library.seasonRatings)
        showDetail = ShowDetailServices(
            catalog: catalog,
            tmdb: sources.tmdb,
            scores: sources.scores,
            tvmaze: sources.tvmaze,
            streaming: streaming,
            overrides: shared.overrides,
            groupRatings: groupRatings,
            groupWatched: library.watched,
            guide: shared.guide,
            region: region,
            catchUp: sources.catchUp
        )
        search = SearchServices(tmdb: sources.tmdb, streaming: streaming, guide: shared.guide, region: region)
        let services = MemberServices(
            home: HomeServices(
                catalog: catalog, tvmaze: sources.tvmaze, streaming: streaming, scores: sources.scores, groupRatings: groupRatings,
                region: region
            ),
            profile: ProfileServices(
                watched: library.watched, catalog: catalog, streaming: streaming, region: region, now: sources.profileNow,
                matcher: sources.matcher
            ),
            activity: ActivityServices(
                library: library, members: shared.members, changes: shared.groupChanges, reactions: shared.reactions
            ),
            members: shared.members,
            safety: shared.safety,
            privacy: shared.privacy,
            popular: shared.popular,
            streaming: streaming,
            region: region,
            catalog: catalog,
            tmdb: sources.tmdb,
            readsWithIntelligence: sources.readsWithIntelligence
        )
        members = MemberCache(
            backends: library, services: services, preferences: sources.preferences, snapshots: snapshots, gate: gate
        )
        guide = shared.guide
        self.region = region
        preferences = sources.preferences
        interpreter = sources.interpreter
    }

    /// What someone without an account looks around with: the same shows, and nothing of any member's.
    static func visitor(splits: any SeasonSplitBackend, guide: any StreamingGuideBackend, sources: ShowSources, gate: AccountGate) -> Self {
        let nobody = VisitorShared()
        return DataServices(
            library: .visitor,
            shared: SharedBackends(
                splits: VisitorSeasonSplits(reading: splits), overrides: nobody, members: nobody, groupChanges: nobody, guide: guide,
                safety: nobody, reactions: nobody, privacy: nobody, popular: nobody
            ),
            sources: sources, snapshots: LibrarySnapshotStore(directory: nil), gate: gate
        )
    }
}

/// Where shows come from, whoever is looking: TMDB, TVmaze, the scores, and what this device can do.
struct ShowSources {
    let tmdb: any TmdbService
    let tvmaze: any TvmazeService
    let scores: ScoreBook
    let region: String
    let catchUp: any CatchUpWriter
    let interpreter: (any SearchInterpreter)?
    /// Apple Intelligence choosing what Watch Time compares with; nil where the device doesn't have it.
    let matcher: (any ActivityMatcher)?
    let preferences: UserDefaults
    /// Whether imports read with Apple Intelligence; never offline, so UI tests read the same way every time.
    let readsWithIntelligence: Bool
    /// The day the profile's figures are worked out for.
    var profileNow: @Sendable () -> Date = { .now }

    /// Over the network, with one disk cache.
    static func live() -> ShowSources {
        let cache = ExpiringDiskCache.standard()
        Task(priority: .utility) { await cache.prune() }
        let http = CachedHTTPClient.live(cache: cache)
        return ShowSources(
            tmdb: TmdbClient(http: http, apiKey: Secrets.tmdbAPIKey),
            tvmaze: TvmazeClient(http: http),
            scores: ScoreBook(trakt: TraktClient(http: http, clientID: Secrets.traktClientID)),
            region: RegionResolver.current(),
            catchUp: onDeviceCatchUp(),
            interpreter: SearchIntelligence.onDevice,
            matcher: onDeviceMatcher(),
            preferences: .standard,
            readsWithIntelligence: true
        )
    }

    /// Apple Intelligence's writer from iOS 26; before it, no catch-up is offered.
    private static func onDeviceCatchUp() -> any CatchUpWriter {
        guard #available(iOS 26, *) else { return NoCatchUpWriter() }
        return OnDeviceCatchUpWriter()
    }

    private static func onDeviceMatcher() -> (any ActivityMatcher)? {
        guard #available(iOS 26, *) else { return nil }
        return OnDeviceActivityMatcher.ifReady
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
    let readsWithIntelligence: Bool
}
