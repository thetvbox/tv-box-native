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

    /// TMDB, OMDb, and TVmaze over the network with a disk cache, and the member's rows in Supabase.
    static func live(library: LibraryBackends, shared: SharedBackends) -> DataServices {
        let http = CachedHTTPClient(cache: .standard())
        let tmdb = TmdbClient(http: http, apiKey: Secrets.tmdbAPIKey)
        let tvmaze = TvmazeClient(http: http)
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: tvmaze, splits: shared.splits)
        let streaming = StreamingResolver(tmdb: tmdb, overrides: shared.overrides)
        let region = RegionResolver.current()
        let scores = ScoreBook(
            trakt: TraktClient(http: http, clientID: Secrets.traktClientID),
            omdb: OmdbClient(http: http, apiKey: Secrets.omdbAPIKey),
            tomatoes: WikidataClient(http: http)
        )
        let groupRatings = GroupRatingsBook(shows: shared.showRatings, seasons: shared.seasonRatings)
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
            library: library, seasonRatings: shared.seasonRatings, members: shared.members, changes: shared.groupChanges, catalog: catalog,
            reactions: shared.reactions
        )
        let members = MemberServices(
            home: home, profile: profile, activity: activity, members: shared.members, safety: shared.safety, catalog: catalog, tmdb: tmdb,
            readsWithIntelligence: true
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

    /// TMDB itself, for the App Store screenshots' real shows and artwork.
    static var tourCatalog: TmdbClient {
        TmdbClient(http: CachedHTTPClient(cache: .standard()), apiKey: Secrets.tmdbAPIKey)
    }

    /// The scores those real shows have, so the screenshots only show what the app does.
    static var tourScores: ScoreBook {
        let http = CachedHTTPClient(cache: .standard())
        return ScoreBook(
            trakt: TraktClient(http: http, clientID: Secrets.traktClientID),
            omdb: OmdbClient(http: http, apiKey: Secrets.omdbAPIKey),
            tomatoes: WikidataClient(http: http)
        )
    }

    /// The bundled catalog and in-memory rows, so UI tests never touch the network; `watching` starts partway through some shows.
    static func offline(scenario: UITestScenario, preferences: UserDefaults, faults: OfflineFaults) -> DataServices {
        let tmdb: any TmdbService = OfflineConstants.usesLiveCatalog ? tourCatalog : OfflineCatalog(faults: faults)
        let scores = OfflineScores(faults: faults)
        let overrides = OfflineStreamingOverrideBackend(faults: faults)
        let seeded = scenario == .watching
        let now = Date.now
        let ratings = OfflineRatings(seeded: seeded, now: now, faults: faults)
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: scores, splits: scores)
        let streaming = StreamingResolver(tmdb: tmdb, overrides: overrides)
        let follows = OfflineFollowsBackend(rows: seeded ? OfflineSocialSeeds.follows(now: now) : [], faults: faults)
        let library = offlineLibrary(ratings: ratings, follows: follows, seeded: seeded, now: now, faults: faults)
        let guide = OfflineStreamingGuide(faults: faults)
        let scoreBook = OfflineConstants.usesLiveCatalog ? tourScores : ScoreBook(trakt: scores, omdb: scores, tomatoes: scores)
        let groupRatings = GroupRatingsBook(shows: ratings.shows, seasons: ratings.seasons)
        let services = ShowDetailServices(
            catalog: catalog,
            tmdb: tmdb,
            scores: scoreBook,
            tvmaze: scores,
            streaming: streaming,
            overrides: overrides,
            groupRatings: groupRatings,
            groupWatched: library.watched,
            guide: guide,
            region: OfflineConstants.region,
            catchUp: OfflineCatchUpWriter(faults: faults)
        )
        let home = HomeServices(
            catalog: catalog, tvmaze: scores, streaming: streaming, scores: scoreBook, groupRatings: groupRatings,
            region: OfflineConstants.region
        )
        let profile = ProfileServices(
            watched: library.watched, catalog: catalog, streaming: streaming, region: OfflineConstants.region,
            now: { OfflineConstants.today }
        )
        let directory = OfflineMembersBackend(members: seeded ? OfflineSocialSeeds.members(now: now) : [], faults: faults)
        let arrives = seeded && ProcessInfo.processInfo.arguments.contains(OfflineConstants.liveActivityArgument)
        let changes = OfflineGroupChangesBackend(ratings: ratings.shows, arrives: arrives)
        let activity = ActivityServices(
            library: library, seasonRatings: ratings.seasons, members: directory, changes: changes, catalog: catalog,
            reactions: OfflineReactionsBackend(seeded: seeded, faults: faults)
        )
        let members = MemberServices(
            home: home, profile: profile, activity: activity, members: directory,
            safety: OfflineMemberSafetyBackend(follows: follows, faults: faults), catalog: catalog, tmdb: tmdb
        )
        return DataServices(
            showDetail: services,
            search: SearchServices(tmdb: tmdb, streaming: streaming, guide: guide, region: OfflineConstants.region),
            guide: guide,
            region: OfflineConstants.region,
            // Nothing kept between UI test runs, so no test starts from another's rows.
            members: MemberCache(
                backends: library, services: members, preferences: preferences, snapshots: LibrarySnapshotStore(directory: nil)
            ),
            preferences: preferences,
            interpreter: SearchIntelligence.offline
        )
    }

    /// The member's library and, in the `watching` scenario, the rest of the group's rows beside it.
    private static func offlineLibrary(
        ratings: OfflineRatings, follows: OfflineFollowsBackend, seeded: Bool, now: Date, faults: OfflineFaults
    ) -> LibraryBackends {
        let userID = AppUser.sample().id
        let usernames = OfflineSocialSeeds.usernames
        let lists = seeded ? OfflineGroupSeeds.lists(now: now) : ([], [])
        let recap = ProcessInfo.processInfo.arguments.contains(OfflineConstants.Recap.argument)
        let airing = ProcessInfo.processInfo.arguments.contains(OfflineConstants.Airing.argument)
        let heavy = ProcessInfo.processInfo.arguments.contains(OfflineConstants.Heavy.argument)
        let mine = ProcessInfo.processInfo.arguments.contains(OfflineConstants.Heavy.mineArgument)
        let years = ProcessInfo.processInfo.arguments.contains(OfflineConstants.WatchYears.argument)
        let fullYear = ProcessInfo.processInfo.arguments.contains(OfflineConstants.FullYear.argument)
        let watched = OfflineSeeds.watched(userID: userID, now: now) + OfflineGroupSeeds.watched(now: now)
            + (recap ? OfflineRecapSeeds.watched(userID: userID, now: now) : [])
            + (airing ? OfflineAiringSeeds.watched(userID: userID, now: now) : [])
            + (heavy ? OfflineHeavySeeds.watched(now: now) : [])
            + (mine ? OfflineHeavySeeds.watched(userID, now: now) + OfflineHeavySeeds.inProgress(userID, now: now) : [])
            + (years ? OfflineWatchYearsSeeds.watched(userID: userID, now: now) : [])
            + (fullYear ? OfflineFullYearSeeds.watched(userID: userID, now: now) : [])
        let rewatches = OfflineGroupSeeds.rewatches(now: now) + (recap ? OfflineRecapSeeds.rewatches(userID: userID, now: now) : [])
        let started = OfflineSeeds.started(userID: userID, now: now) + OfflineGroupSeeds.started(now: now)
            + (airing ? OfflineAiringSeeds.started(userID: userID, now: now) : [])
        return LibraryBackends(
            watched: OfflineWatchedBackend(rows: seeded ? watched : [], usernames: usernames, faults: faults),
            ratings: ratings.shows,
            watchlist: OfflineShowRowBackend<WatchlistItem>(
                rows: seeded ? OfflineSeeds.watchlist(userID: userID, now: now) : [], usernames: usernames, faults: faults
            ),
            started: OfflineShowRowBackend<ShowStarted>(rows: seeded ? started : [], usernames: usernames, faults: faults),
            dismissed: OfflineShowRowBackend<ShowDismissed>(usernames: usernames, faults: faults),
            dropped: OfflineShowRowBackend<ShowDropped>(usernames: usernames, faults: faults),
            rewatches: OfflineRewatchBackend(rows: seeded ? rewatches : [], faults: faults),
            lists: OfflineListsBackend(lists: lists.0, items: lists.1, faults: faults),
            follows: follows,
            seasonRatings: ratings.seasons
        )
    }
}

/// The group's shared rows that show screens read beside the member's own library.
struct SharedBackends {
    let splits: any SeasonSplitBackend
    let overrides: any StreamingOverrideBackend
    let showRatings: any ShowRowBackend<ShowRating>
    let seasonRatings: any SeasonRatingBackend
    let members: any MembersBackend
    let groupChanges: any GroupChangesBackend
    let guide: any StreamingGuideBackend
    let safety: any MemberSafetyBackend
    let reactions: any ReactionsBackend
}

/// What the per-member screens read from besides the member's library.
struct MemberServices {
    let home: HomeServices
    let profile: ProfileServices
    let activity: ActivityServices
    let members: any MembersBackend
    let safety: any MemberSafetyBackend
    let catalog: ShowCatalog
    /// TMDB itself, for finding the shows in another tracker's history.
    let tmdb: any TmdbService
    /// Whether imports read with Apple Intelligence; never offline, so UI tests read the same way every time.
    var readsWithIntelligence = false
}
