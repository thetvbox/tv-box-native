import Foundation
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxHome
import TVBoxImport
import TVBoxIntents
import TVBoxProfile
import TVBoxSearch
import TVBoxShowDetail
import TVBoxSocial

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
        let services = ShowDetailServices(
            catalog: catalog,
            tmdb: tmdb,
            omdb: OmdbClient(http: http, apiKey: Secrets.omdbAPIKey),
            tomatoes: WikidataClient(http: http),
            tvmaze: tvmaze,
            streaming: streaming,
            overrides: shared.overrides,
            showRatings: shared.showRatings,
            seasonRatings: shared.seasonRatings,
            groupWatched: library.watched,
            guide: shared.guide,
            region: region,
            catchUp: Self.onDeviceCatchUp()
        )
        let home = HomeServices(catalog: catalog, tvmaze: tvmaze, streaming: streaming, region: region)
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
    static var tourCatalogScores: OmdbClient {
        OmdbClient(http: CachedHTTPClient(cache: .standard()), apiKey: Secrets.omdbAPIKey)
    }

    /// The bundled catalog and in-memory rows, so UI tests never touch the network; `watching` starts partway through some shows.
    static func offline(scenario: UITestScenario, preferences: UserDefaults, faults: OfflineFaults) -> DataServices {
        let tmdb: any TmdbService = OfflineConstants.usesLiveCatalog ? tourCatalog : OfflineCatalog(faults: faults)
        let scores = OfflineScores(faults: faults)
        let overrides = OfflineStreamingOverrideBackend(faults: faults)
        let seeded = scenario == .watching
        let now = Date.now
        let usernames = OfflineSocialSeeds.usernames
        let ratings = OfflineShowRowBackend<ShowRating>(
            rows: seeded ? OfflineSeeds.ratings(userID: AppUser.sample().id, now: now) + groupRatings(now: now) : [],
            usernames: usernames,
            faults: faults
        )
        let seasonRatings = OfflineSeasonRatingBackend(
            rows: seeded ? OfflineGroupSeeds.seasonRatings(now: now) : [], usernames: usernames, faults: faults
        )
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: scores, splits: scores)
        let streaming = StreamingResolver(tmdb: tmdb, overrides: overrides)
        let follows = OfflineFollowsBackend(rows: seeded ? OfflineSocialSeeds.follows(now: now) : [], faults: faults)
        let library = offlineLibrary(ratings: ratings, follows: follows, seeded: seeded, now: now, faults: faults)
        let guide = OfflineStreamingGuide(faults: faults)
        let services = ShowDetailServices(
            catalog: catalog,
            tmdb: tmdb,
            omdb: OfflineConstants.usesLiveCatalog ? tourCatalogScores : scores,
            tomatoes: scores,
            tvmaze: scores,
            streaming: streaming,
            overrides: overrides,
            showRatings: ratings,
            seasonRatings: seasonRatings,
            groupWatched: library.watched,
            guide: guide,
            region: OfflineConstants.region,
            catchUp: OfflineCatchUpWriter(faults: faults)
        )
        let home = HomeServices(catalog: catalog, tvmaze: scores, streaming: streaming, region: OfflineConstants.region)
        let profile = ProfileServices(watched: library.watched, catalog: catalog, streaming: streaming, region: OfflineConstants.region)
        let directory = OfflineMembersBackend(members: seeded ? OfflineSocialSeeds.members(now: now) : [], faults: faults)
        let arrives = seeded && ProcessInfo.processInfo.arguments.contains(OfflineConstants.liveActivityArgument)
        let changes = OfflineGroupChangesBackend(ratings: ratings, arrives: arrives)
        let activity = ActivityServices(
            library: library, seasonRatings: seasonRatings, members: directory, changes: changes, catalog: catalog,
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

    /// The group's ratings, with the long histories the performance tests ask for.
    private static func groupRatings(now: Date) -> [ShowRating] {
        let asked = ProcessInfo.processInfo.arguments
        return OfflineGroupSeeds.ratings(now: now)
            + (asked.contains(OfflineConstants.Heavy.argument) ? OfflineHeavySeeds.ratings(now: now) : [])
            + (asked.contains(OfflineConstants.Heavy.mineArgument) ? OfflineHeavySeeds.ratings(AppUser.sample().id, now: now) : [])
    }

    /// The member's library and, in the `watching` scenario, the rest of the group's rows beside it.
    private static func offlineLibrary(
        ratings: OfflineShowRowBackend<ShowRating>, follows: OfflineFollowsBackend, seeded: Bool, now: Date, faults: OfflineFaults
    ) -> LibraryBackends {
        let userID = AppUser.sample().id
        let usernames = OfflineSocialSeeds.usernames
        let lists = seeded ? OfflineGroupSeeds.lists(now: now) : ([], [])
        let recap = ProcessInfo.processInfo.arguments.contains(OfflineConstants.Recap.argument)
        let airing = ProcessInfo.processInfo.arguments.contains(OfflineConstants.Airing.argument)
        let heavy = ProcessInfo.processInfo.arguments.contains(OfflineConstants.Heavy.argument)
        let mine = ProcessInfo.processInfo.arguments.contains(OfflineConstants.Heavy.mineArgument)
        let years = ProcessInfo.processInfo.arguments.contains(OfflineConstants.WatchYears.argument)
        let watched = OfflineSeeds.watched(userID: userID, now: now) + OfflineGroupSeeds.watched(now: now)
            + (recap ? OfflineRecapSeeds.watched(userID: userID, now: now) : [])
            + (airing ? OfflineAiringSeeds.watched(userID: userID, now: now) : [])
            + (heavy ? OfflineHeavySeeds.watched(now: now) : [])
            + (mine ? OfflineHeavySeeds.watched(userID, now: now) + OfflineHeavySeeds.inProgress(userID, now: now) : [])
            + (years ? OfflineWatchYearsSeeds.watched(userID: userID, now: now) : [])
        let rewatches = OfflineGroupSeeds.rewatches(now: now) + (recap ? OfflineRecapSeeds.rewatches(userID: userID, now: now) : [])
        let started = OfflineSeeds.started(userID: userID, now: now) + OfflineGroupSeeds.started(now: now)
            + (airing ? OfflineAiringSeeds.started(userID: userID, now: now) : [])
        return LibraryBackends(
            watched: OfflineWatchedBackend(rows: seeded ? watched : [], usernames: usernames, faults: faults),
            ratings: ratings,
            watchlist: OfflineShowRowBackend<WatchlistItem>(
                rows: seeded ? OfflineSeeds.watchlist(userID: userID, now: now) : [], usernames: usernames, faults: faults
            ),
            started: OfflineShowRowBackend<ShowStarted>(rows: seeded ? started : [], usernames: usernames, faults: faults),
            dismissed: OfflineShowRowBackend<ShowDismissed>(usernames: usernames, faults: faults),
            dropped: OfflineShowRowBackend<ShowDropped>(usernames: usernames, faults: faults),
            rewatches: OfflineRewatchBackend(rows: seeded ? rewatches : [], faults: faults),
            lists: OfflineListsBackend(lists: lists.0, items: lists.1, faults: faults),
            follows: follows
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

/// Keeps the signed-in member's library and screens alive across the app lock, and starts fresh ones when someone else signs in.
@MainActor
final class MemberCache {
    /// Whose library to read ahead at the next launch, while signing in is still being checked.
    private static let lastMemberKey = "last-member"

    private let backends: LibraryBackends
    private let services: MemberServices
    private let preferences: UserDefaults
    /// Each member's library as last read, so a launch draws Home and profiles at once while they read the server again.
    private let snapshots: LibrarySnapshotStore
    private var currentLibrary: UserLibrary?
    private var keptSnapshot: LibrarySnapshot?
    private var currentHome: HomeModel?
    private var currentProfile: ProfileModel?
    private var currentDirectory: MembersModel?
    private var currentActivity: ActivityModel?
    private var currentReactions: ReactionsModel?
    private var currentBlocks: BlockList?
    /// Other members' profiles opened this session, so a page pushed from one shares what the profile already read.
    private var publicProfiles: [UUID: ProfileModel] = [:]

    init(backends: LibraryBackends, services: MemberServices, preferences: UserDefaults, snapshots: LibrarySnapshotStore) {
        self.backends = backends
        self.services = services
        self.preferences = preferences
        self.snapshots = snapshots
        guard let last = preferences.string(forKey: Self.lastMemberKey).flatMap(UUID.init(uuidString:)) else { return }
        Task(priority: .userInitiated) { await snapshots.readAhead(userID: last) }
    }

    /// Keeps the signed-in member's library and every profile opened this session for the next launch, off the main thread.
    func keepSnapshots() {
        let mine = currentLibrary.map { [($0.userID, currentProfile?.snapshot ?? $0.snapshot)] } ?? []
        let others = publicProfiles.filter { $0.value.phase == .loaded }.map { ($0.key, $0.value.snapshot) }
        let snapshots = snapshots
        Task.detached(priority: .utility) {
            for (memberID, snapshot) in mine + others { snapshots.write(snapshot, userID: memberID) }
        }
    }

    /// Forgets every kept library, as signing out does.
    func forgetSnapshots() {
        preferences.removeObject(forKey: Self.lastMemberKey)
        snapshots.removeAll()
    }

    func library(for userID: UUID) -> UserLibrary {
        if let currentLibrary, currentLibrary.userID == userID { return currentLibrary }
        let library = UserLibrary(userID: userID, backends: backends)
        preferences.set(userID.uuidString, forKey: Self.lastMemberKey)
        keptSnapshot = snapshots.read(userID: userID)
        if let keptSnapshot { library.restore(keptSnapshot) }
        currentLibrary = library
        currentHome = nil
        currentProfile = nil
        currentDirectory = nil
        currentActivity = nil
        currentReactions = nil
        currentBlocks = nil
        publicProfiles = [:]
        return library
    }

    func home(for userID: UUID) -> HomeModel {
        let library = library(for: userID)
        if let currentHome { return currentHome }
        let home = HomeModel(library: library, services: services.home)
        currentHome = home
        return home
    }

    func profile(for userID: UUID) -> ProfileModel {
        let library = library(for: userID)
        if let currentProfile { return currentProfile }
        let profile = ProfileModel(library: library, services: services.profile)
        if let keptSnapshot { profile.restore(keptSnapshot) }
        currentProfile = profile
        return profile
    }

    /// Everyone in the group, with the member's follows.
    func directory(for userID: UUID) -> MembersModel {
        let library = library(for: userID)
        if let currentDirectory { return currentDirectory }
        let directory = MembersModel(backend: services.members, follows: library.follows, userID: userID)
        currentDirectory = directory
        return directory
    }

    /// Who the member has blocked, shared by every profile and Settings.
    func blocks(for userID: UUID) -> BlockList {
        _ = library(for: userID)
        if let currentBlocks { return currentBlocks }
        let blocks = BlockList(backend: services.safety, userID: userID)
        currentBlocks = blocks
        return blocks
    }

    /// The group feed, sharing the member's follows with Members and Profile.
    func activity(for userID: UUID) -> ActivityModel {
        let library = library(for: userID)
        if let currentActivity { return currentActivity }
        let activity = ActivityModel(
            services: services.activity,
            follows: library.follows,
            seen: ActivitySeenStore(defaults: preferences, userID: userID),
            userID: userID
        )
        currentActivity = activity
        return activity
    }

    /// Reactions on the group feed, kept with it.
    func reactions(for userID: UUID) -> ReactionsModel {
        _ = library(for: userID)
        if let currentReactions { return currentReactions }
        let reactions = ReactionsModel(services: services.activity, userID: userID)
        currentReactions = reactions
        return reactions
    }

    /// Another member's profile, kept for the session so its pages share it; the profile reads it fresh each time it opens.
    func publicProfile(of memberID: UUID) -> ProfileModel {
        if let profile = publicProfiles[memberID] { return profile }
        let snapshots = snapshots
        let library = UserLibrary(userID: memberID, backends: backends)
        let profile = ProfileModel(library: library, services: services.profile) { await snapshots.readAside(userID: memberID) }
        publicProfiles[memberID] = profile
        return profile
    }

    // periphery:ignore - TMDB for Visual Intelligence's searches, which build only for devices the scan doesn't see
    var tmdb: any TmdbService { services.tmdb }

    /// Bringing in history from another tracker; once it's saved, Profile and Home read the member's library again.
    func importer(for userID: UUID, artwork: ImagePipeline) -> ImportModel {
        let profile = profile(for: userID)
        let home = home(for: userID)
        let library = ImportLibrary(watched: backends.watched) { show in
            _ = try await home.addToWatchlist(ShowEntity(id: show.id, name: show.name, posterPath: show.posterPath))
        } refresh: {
            await profile.refresh()
            await home.refresh()
        }
        return ImportModel(userID: userID, tmdb: services.tmdb, library: library, reading: reading(artwork: artwork))
    }

    /// Search's camera, which names the show in a picture the way Import does.
    func camera(artwork: ImagePipeline) -> ShowCameraModel {
        ShowCameraModel(spotter: ShowSpotter(tmdb: services.tmdb, reading: reading(artwork: artwork)))
    }

    /// How pictures are read: Vision, and Apple Intelligence where the device has it.
    private func reading(artwork: ImagePipeline) -> ImportReading {
        ImportReading(
            vision: AppDocumentVision(artwork: artwork),
            interpreter: services.readsWithIntelligence ? ImportIntelligence.interpreter : nil
        )
    }

    /// One member's history with one show, as the viewer sees it.
    func showDiary(of memberID: UUID, showID: Int, viewer userID: UUID) -> ShowDiaryModel {
        ShowDiaryModel(memberID: memberID, showID: showID, viewerID: userID, backends: ShowDiaryBackends(library: backends))
    }

    /// The signed-in member side by side with another.
    func comparison(of userID: UUID, with memberID: UUID) -> CompareModel {
        CompareModel(myID: userID, theirID: memberID, ratings: backends.ratings, catalog: services.catalog)
    }

    /// A member's list, which the signed-in member can change when it is theirs.
    func listDetail(_ route: ListRoute, viewer userID: UUID) -> ListDetailModel {
        ListDetailModel(
            listID: route.id, ownerID: route.owner.id, viewerID: userID, backend: backends.lists, viewerLists: library(for: userID).lists
        )
    }
}
