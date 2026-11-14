import TVBoxActivity
import TVBoxCore
import TVBoxHome
import TVBoxProfile
import TVBoxSearch
import TVBoxShowDetail
import TVBoxSocial

/// Offline services and models shared by SwiftUI previews.
enum PreviewSamples {
    static var user: AppUser { AppUser.sample() }
    static var route: MemberRoute { MemberRoute(id: user.id, username: user.username) }
    static var owner: ProfileOwner { ProfileOwner(member: route, isYou: true) }
    static var members: MemberCache { environment().data.members }
    static var search: SearchServices { environment().data.search }
    static var home: HomeModel { members.home(for: user.id) }
    static var profile: ProfileModel { members.profile(for: user.id) }
    static var activity: ActivityModel { members.activity(for: user.id) }
    static var directory: MembersModel { members.directory(for: user.id) }

    static func environment(_ scenario: UITestScenario = .watching) -> AppEnvironment {
        AppEnvironment(mode: .uiTest(scenario))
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
