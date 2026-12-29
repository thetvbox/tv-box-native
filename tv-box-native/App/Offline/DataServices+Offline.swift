import Foundation
import TVBoxCore
import TVBoxData
import TVBoxSearch
import TVBoxSocial

/// What one offline launch shares between a visitor's screens and a member's.
struct OfflineLaunch {
    let faults: OfflineFaults
    let pictures: MemberPictures
    let gate: AccountGate
    /// TVmaze, Trakt, and the season splits, answered from memory.
    let scores: OfflineScores
    let sources: ShowSources

    init(preferences: UserDefaults, faults: OfflineFaults, pictures: MemberPictures, gate: AccountGate) {
        self.faults = faults
        self.pictures = pictures
        self.gate = gate
        scores = OfflineScores(faults: faults)
        sources = ShowSources(
            tmdb: OfflineConstants.usesLiveCatalog ? DataServices.tourCatalog : OfflineCatalog(faults: faults),
            tvmaze: OfflineConstants.usesLiveCatalog ? DataServices.tourSchedules : scores,
            scores: OfflineConstants.usesLiveCatalog ? DataServices.tourScores : ScoreBook(trakt: scores),
            region: OfflineConstants.region,
            catchUp: OfflineCatchUpWriter(faults: faults),
            interpreter: SearchIntelligence.offline,
            matcher: OfflineActivityMatcher.ifAsked,
            preferences: preferences,
            readsWithIntelligence: false,
            profileNow: { OfflineConstants.today }
        )
    }
}

/// The same services answered from the bundled catalog and memory, for UI tests and the App Store's screenshots.
extension DataServices {
    /// TMDB itself, for the App Store screenshots' real shows and artwork.
    static var tourCatalog: TmdbClient {
        TmdbClient(http: CachedHTTPClient(cache: .standard()), apiKey: Secrets.tmdbAPIKey)
    }

    /// The days those real shows air, as the app corrects TMDB's.
    static var tourSchedules: TvmazeClient {
        TvmazeClient(http: CachedHTTPClient(cache: .standard()))
    }

    /// The scores those real shows have, so the screenshots only show what the app does.
    static var tourScores: ScoreBook {
        let http = CachedHTTPClient(cache: .standard())
        return ScoreBook(trakt: TraktClient(http: http, clientID: Secrets.traktClientID))
    }

    /// The bundled catalog and in-memory rows, so UI tests never touch the network; `watching` starts partway through some shows.
    static func offline(scenario: UITestScenario, launch: OfflineLaunch) -> DataServices {
        let faults = launch.faults
        let seeded = scenario == .watching
        let now = Date.now
        let ratings = OfflineRatings(seeded: seeded, now: now, faults: faults)
        // Someone joining from a friend's invitation has that friend to go to.
        let isInvited = ProcessInfo.processInfo.arguments.contains(UITestArgument.invited)
        let people = seeded || isInvited ? OfflineSocialSeeds.members(now: now) : []
        let follows = OfflineFollowsBackend(rows: seeded ? OfflineSocialSeeds.rows(now: now) : .init(), people: people, faults: faults)
        let arrives = seeded && ProcessInfo.processInfo.arguments.contains(UITestArgument.liveActivity)
        return DataServices(
            library: offlineLibrary(ratings: ratings, follows: follows, seeded: seeded, now: now, faults: faults),
            shared: SharedBackends(
                splits: launch.scores,
                overrides: OfflineStreamingOverrideBackend(faults: faults),
                members: PicturedMembers(
                    OfflineMembersBackend(people: people, follows: follows, faults: faults), pictures: launch.pictures
                ),
                groupChanges: OfflineGroupChangesBackend(ratings: ratings.shows, arrives: arrives),
                guide: OfflineStreamingGuide(faults: faults),
                safety: OfflineMemberSafetyBackend(follows: follows, faults: faults),
                reactions: OfflineReactionsBackend(seeded: seeded, faults: faults),
                privacy: OfflinePrivacyBackend(faults: faults),
                popular: OfflinePopularShowsBackend(seeded: seeded, faults: faults)
            ),
            sources: launch.sources,
            // Nothing kept between UI test runs, so no test starts from another's rows.
            snapshots: LibrarySnapshotStore(directory: nil),
            gate: launch.gate
        )
    }

    /// What someone looking around sees, offline.
    static func offlineVisitor(launch: OfflineLaunch) -> DataServices {
        .visitor(splits: launch.scores, guide: OfflineStreamingGuide(faults: launch.faults), sources: launch.sources, gate: launch.gate)
    }

    /// The member's library and, in the `watching` scenario, the rest of the group's rows beside it.
    private static func offlineLibrary(
        ratings: OfflineRatings, follows: OfflineFollowsBackend, seeded: Bool, now: Date, faults: OfflineFaults
    ) -> LibraryBackends {
        let userID = AppUser.sample().id
        let usernames = OfflineSocialSeeds.usernames
        let lists = seeded ? OfflineGroupSeeds.lists(now: now) : ([], [])
        let recap = ProcessInfo.processInfo.arguments.contains(UITestArgument.recap)
        let crowd = ProcessInfo.processInfo.arguments.contains(UITestArgument.crowd)
        let airing = ProcessInfo.processInfo.arguments.contains(UITestArgument.airing)
        let heavy = ProcessInfo.processInfo.arguments.contains(UITestArgument.heavy)
        let mine = ProcessInfo.processInfo.arguments.contains(UITestArgument.heavyMine)
        let years = ProcessInfo.processInfo.arguments.contains(UITestArgument.watchYears)
        let airingNow = ProcessInfo.processInfo.arguments.contains(UITestArgument.airingNow)
        let fullYear = ProcessInfo.processInfo.arguments.contains(UITestArgument.fullYear)
        let watched = OfflineSeeds.watched(userID: userID, now: now) + OfflineGroupSeeds.watched(now: now)
            + (crowd ? OfflineCrowdSeeds.watched(now: now) : [])
            + (recap ? OfflineRecapSeeds.watched(userID: userID, now: now) : [])
            + (airing ? OfflineAiringSeeds.watched(userID: userID, now: now) : [])
            + (heavy ? OfflineHeavySeeds.watched(now: now) : [])
            + (mine ? OfflineHeavySeeds.watched(userID, now: now) + OfflineHeavySeeds.inProgress(userID, now: now) : [])
            + (years ? OfflineWatchYearsSeeds.watched(userID: userID, now: now) : [])
            + (airingNow ? OfflineAiringNowSeeds.watched(userID: userID, now: now) : [])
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
