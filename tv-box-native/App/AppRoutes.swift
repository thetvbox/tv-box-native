import Observation
import TVBoxSearch

/// Where the signed-in app is: the tab, Home's and Search's pages, which outlive the app lock, and the sheets a push can open.
@MainActor
@Observable
final class AppRoutes {
    var selectedTab: AppTab = .home
    var homePath: [PeopleRoute] = []
    var searchPath: [ShowRoute] = []
    var activityPath: [PeopleRoute] = []
    var profilePath: [PeopleRoute] = []
    var searchQuery = ""
    var searchTokens: [SearchFacet] = []
    var showingNotifications = false
    var notificationsPath: [PeopleRoute] = []
    var showingSettings = false

    /// Opens the notifications sheet, on the page a tapped push is about when there is one.
    func openNotifications(at route: PeopleRoute? = nil) {
        showingSettings = false
        notificationsPath = route.map { [$0] } ?? []
        showingNotifications = true
    }

    /// Opens a show on Home, from anywhere in the app.
    func openOnHome(_ route: ShowRoute) {
        selectedTab = .home
        homePath = [.show(route)]
    }
}
