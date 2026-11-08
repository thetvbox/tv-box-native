import Observation

/// Where the signed-in app is: the tab and the search, which outlive the app lock, and the sheets a push can open.
@MainActor
@Observable
final class AppRoutes {
    var selectedTab: AppTab = .home
    var searchPath: [ShowRoute] = []
    var searchQuery = ""
    var showingNotifications = false
    var showingSettings = false
}
