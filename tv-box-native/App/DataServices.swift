import Foundation
import TVBoxCore
import TVBoxData
import TVBoxHome
import TVBoxProfile
import TVBoxSearch
import TVBoxShowDetail
import TVBoxSocial

/// The catalog, scores, streaming, and library backends every show screen reads from.
struct DataServices {
    let showDetail: ShowDetailServices
    let search: SearchServices
    let members: MemberCache
    /// Where small per-device choices, such as recent searches, are kept.
    let preferences: UserDefaults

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
            tvmaze: tvmaze,
            streaming: streaming,
            overrides: shared.overrides,
            showRatings: shared.showRatings,
            seasonRatings: shared.seasonRatings,
            region: region
        )
        let home = HomeServices(catalog: catalog, tvmaze: tvmaze, streaming: streaming, region: region)
        let profile = ProfileServices(watched: library.watched, catalog: catalog, streaming: streaming, region: region)
        return DataServices(
            showDetail: services,
            search: SearchServices(tmdb: tmdb, streaming: streaming, region: region),
            members: MemberCache(backends: library, services: MemberServices(home: home, profile: profile, members: shared.members)),
            preferences: .standard
        )
    }

    /// The bundled catalog and in-memory rows, so UI tests never touch the network; `watching` starts partway through some shows.
    static func offline(scenario: UITestScenario, preferences: UserDefaults) -> DataServices {
        let tmdb = OfflineCatalog()
        let scores = OfflineScores()
        let overrides = OfflineStreamingOverrideBackend()
        let seeded = scenario == .watching
        let now = Date.now
        let usernames = OfflineSocialSeeds.usernames
        let ratings = OfflineShowRowBackend<ShowRating>(
            rows: seeded ? OfflineSeeds.ratings(userID: AppUser.sample().id, now: now) + OfflineGroupSeeds.ratings(now: now) : [],
            usernames: usernames
        )
        let seasonRatings = OfflineSeasonRatingBackend(rows: seeded ? OfflineGroupSeeds.seasonRatings(now: now) : [], usernames: usernames)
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
            seasonRatings: seasonRatings,
            region: OfflineConstants.region
        )
        let home = HomeServices(catalog: catalog, tvmaze: scores, streaming: streaming, region: OfflineConstants.region)
        let library = offlineLibrary(ratings: ratings, seeded: seeded, now: now)
        let profile = ProfileServices(watched: library.watched, catalog: catalog, streaming: streaming, region: OfflineConstants.region)
        let members = OfflineMembersBackend(members: seeded ? OfflineSocialSeeds.members(now: now) : [])
        return DataServices(
            showDetail: services,
            search: SearchServices(tmdb: tmdb, streaming: streaming, region: OfflineConstants.region),
            members: MemberCache(backends: library, services: MemberServices(home: home, profile: profile, members: members)),
            preferences: preferences
        )
    }

    /// The member's library and, in the `watching` scenario, the rest of the group's rows beside it.
    private static func offlineLibrary(ratings: OfflineShowRowBackend<ShowRating>, seeded: Bool, now: Date) -> LibraryBackends {
        let userID = AppUser.sample().id
        let usernames = OfflineSocialSeeds.usernames
        let lists = seeded ? OfflineGroupSeeds.lists(now: now) : ([], [])
        let watched = OfflineSeeds.watched(userID: userID, now: now) + OfflineGroupSeeds.watched(now: now)
        let started = OfflineSeeds.started(userID: userID, now: now) + OfflineGroupSeeds.started(now: now)
        return LibraryBackends(
            watched: OfflineWatchedBackend(rows: seeded ? watched : []),
            ratings: ratings,
            watchlist: OfflineShowRowBackend<WatchlistItem>(
                rows: seeded ? OfflineSeeds.watchlist(userID: userID, now: now) : [], usernames: usernames
            ),
            started: OfflineShowRowBackend<ShowStarted>(rows: seeded ? started : [], usernames: usernames),
            dismissed: OfflineShowRowBackend<ShowDismissed>(usernames: usernames),
            dropped: OfflineShowRowBackend<ShowDropped>(usernames: usernames),
            rewatches: OfflineRewatchBackend(),
            lists: OfflineListsBackend(lists: lists.0, items: lists.1),
            follows: OfflineFollowsBackend(rows: seeded ? OfflineSocialSeeds.follows(now: now) : [])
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
}

/// What the per-member screens read from besides the member's library.
struct MemberServices {
    let home: HomeServices
    let profile: ProfileServices
    let members: any MembersBackend
}

/// Keeps the signed-in member's library and screens alive across the app lock, and starts fresh ones when someone else signs in.
@MainActor
final class MemberCache {
    private let backends: LibraryBackends
    private let services: MemberServices
    private var currentLibrary: UserLibrary?
    private var currentHome: HomeModel?
    private var currentProfile: ProfileModel?
    private var currentDirectory: MembersModel?

    init(backends: LibraryBackends, services: MemberServices) {
        self.backends = backends
        self.services = services
    }

    func library(for userID: UUID) -> UserLibrary {
        if let currentLibrary, currentLibrary.userID == userID { return currentLibrary }
        let library = UserLibrary(userID: userID, backends: backends)
        currentLibrary = library
        currentHome = nil
        currentProfile = nil
        currentDirectory = nil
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
}
