import Foundation
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxHome
import TVBoxProfile
import TVBoxSearch
import TVBoxShowDetail
import TVBoxSocial

/// The same services answered from the bundled catalog and memory, for UI tests and the App Store's screenshots.
extension DataServices {
    /// TMDB itself, for the App Store screenshots' real shows and artwork.
    static var tourCatalog: TmdbClient {
        TmdbClient(http: CachedHTTPClient(cache: .standard()), apiKey: Secrets.tmdbAPIKey)
    }

    /// The scores those real shows have, so the screenshots only show what the app does.
    static var tourScores: ScoreBook {
        let http = CachedHTTPClient(cache: .standard())
        return ScoreBook(trakt: TraktClient(http: http, clientID: Secrets.traktClientID))
    }

    /// The bundled catalog and in-memory rows, so UI tests never touch the network; `watching` starts partway through some shows.
    static func offline(
        scenario: UITestScenario, preferences: UserDefaults, faults: OfflineFaults, pictures: MemberPictures
    ) -> DataServices {
        let tmdb: any TmdbService = OfflineConstants.usesLiveCatalog ? tourCatalog : OfflineCatalog(faults: faults)
        let scores = OfflineScores(faults: faults)
        let overrides = OfflineStreamingOverrideBackend(faults: faults)
        let seeded = scenario == .watching
        let now = Date.now
        let ratings = OfflineRatings(seeded: seeded, now: now, faults: faults)
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: scores, splits: scores)
        let streaming = StreamingResolver(tmdb: tmdb, overrides: overrides)
        let people = seeded ? OfflineSocialSeeds.members(now: now) : []
        let follows = OfflineFollowsBackend(rows: seeded ? OfflineSocialSeeds.rows(now: now) : .init(), people: people, faults: faults)
        let library = offlineLibrary(ratings: ratings, follows: follows, seeded: seeded, now: now, faults: faults)
        let guide = OfflineStreamingGuide(faults: faults)
        let scoreBook = OfflineConstants.usesLiveCatalog ? tourScores : ScoreBook(trakt: scores)
        let groupRatings = GroupRatingsBook(shows: library.ratings, seasons: library.seasonRatings)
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
        let region = OfflineConstants.region
        let home = HomeServices(
            catalog: catalog, tvmaze: scores, streaming: streaming, scores: scoreBook, groupRatings: groupRatings, region: region
        )
        let profile = ProfileServices(
            watched: library.watched, catalog: catalog, streaming: streaming, region: OfflineConstants.region,
            now: { OfflineConstants.today }
        )
        let directory = PicturedMembers(OfflineMembersBackend(people: people, follows: follows, faults: faults), pictures: pictures)
        let arrives = seeded && ProcessInfo.processInfo.arguments.contains(UITestArgument.liveActivity)
        let activity = ActivityServices(
            library: library, members: directory,
            changes: OfflineGroupChangesBackend(ratings: ratings.shows, arrives: arrives), catalog: catalog,
            reactions: OfflineReactionsBackend(seeded: seeded, faults: faults)
        )
        let members = MemberServices(
            home: home, profile: profile, activity: activity, members: directory,
            safety: OfflineMemberSafetyBackend(follows: follows, faults: faults), privacy: OfflinePrivacyBackend(faults: faults),
            popular: OfflinePopularShowsBackend(seeded: seeded, faults: faults), streaming: streaming, region: region,
            catalog: catalog, tmdb: tmdb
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
        let recap = ProcessInfo.processInfo.arguments.contains(UITestArgument.recap)
        let airing = ProcessInfo.processInfo.arguments.contains(UITestArgument.airing)
        let heavy = ProcessInfo.processInfo.arguments.contains(UITestArgument.heavy)
        let mine = ProcessInfo.processInfo.arguments.contains(UITestArgument.heavyMine)
        let years = ProcessInfo.processInfo.arguments.contains(UITestArgument.watchYears)
        let fullYear = ProcessInfo.processInfo.arguments.contains(UITestArgument.fullYear)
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
