import Foundation
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxHome
import TVBoxImport
import TVBoxProfile
import TVBoxRecap
import TVBoxSearch
import TVBoxShell
import TVBoxShowDetail
import TVBoxSocial

/// Offline services and models shared by SwiftUI previews.
enum PreviewSamples {
    static var user: AppUser { AppUser.sample() }
    static var route: MemberRoute { MemberRoute(id: user.id, username: user.username) }
    static var owner: ProfileOwner { ProfileOwner(member: route, isYou: true) }
    static var members: MemberCache { environment().data.members }
    static var search: SearchServices { environment().data.search }
    static var searchModel: SearchModel { SearchModel(services: search, recents: RecentSearches(userID: user.id)) }
    static var library: UserLibrary { members.library(for: user.id) }
    static var picks: PicksModel {
        let data = environment().data
        return PicksModel(services: data.search, library: data.members.library(for: user.id))
    }
    static var importer: ImportModel { members.importer(for: user.id, artwork: ImagePipeline()) }
    static var camera: ShowCameraModel { members.camera(artwork: ImagePipeline()) }
    static var home: HomeModel { members.home(for: user.id) }
    static var profile: ProfileModel { members.profile(for: user.id) }
    static var activity: ActivityModel { members.activity(for: user.id) }
    static var reactions: ReactionsModel { members.reactions(for: user.id) }
    static var directory: MembersModel { members.directory(for: user.id) }

    /// Catch Me Up for Severance's first season, written by the offline writer.
    static var catchUp: CatchUpModel {
        CatchUpModel(showName: "Severance", overview: nil, writer: OfflineCatchUpWriter(faults: OfflineFaults())) {
            try await OfflineCatalog().seasonDetail(showID: OfflineConstants.Watching.severance, seasonNumber: 1).episodes
        }
    }

    /// Loads what Search reads first, then the picks made from it.
    static func fill(_ picks: PicksModel, from search: SearchModel) async {
        await search.loadTrending()
        await search.loadFacets()
        await search.loadCharts()
        if let sources = search.pickSources { await picks.load(from: sources) }
    }

    static var recap: RecapModel { RecapModel(source: recapSource) }

    /// This year's review, with Andor finished and hours to count.
    static var yearRecap: YearRecap {
        RecapBuilder.recap(year: Calendar.localGregorian.component(.year, from: .now), from: recapSource, calendar: .localGregorian)
    }

    /// The `watching` scenario's history with what `-uitest-recap` adds.
    private static var recapSource: RecapSource {
        let now = Date.now
        let watched = OfflineSeeds.watched(userID: user.id, now: now) + OfflineRecapSeeds.watched(userID: user.id, now: now)
        return RecapSource(
            ratings: OfflineSeeds.ratings(userID: user.id, now: now),
            seasonRatings: [],
            summaries: Dictionary(grouping: watched, by: \.showID).values.compactMap { ShowWatchSummary(episodes: $0) },
            watched: watched,
            rewatches: OfflineRecapSeeds.rewatches(userID: user.id, now: now)
        )
    }

    static func environment(_ scenario: UITestScenario = .watching) -> AppEnvironment {
        .offline(scenario: scenario)
    }

    static func showDetail(_ showID: Int = OfflineConstants.Watching.severance) -> ShowDetailModel {
        let environment = environment()
        return ShowDetailModel(
            showID: showID,
            user: user,
            library: environment.data.members.library(for: user.id),
            services: environment.data.showDetail
        )
    }
}

/// An age check that's always asked for, answering with one age or not at all.
struct PreviewAgeSignal: AgeSignal {
    let age: DeclaredAge?

    func isRequired() async throws -> Bool { true }

    func standInAge() async throws -> DeclaredAge? {
        guard let age else { throw URLError(.timedOut) }
        return age
    }
}
