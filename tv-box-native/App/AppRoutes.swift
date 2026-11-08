import Observation

/// Where the signed-in app is: the selected tab, which outlives the app lock, and the sheets a push or iOS Settings can open.
@MainActor
@Observable
final class AppRoutes {
    var selectedTab: AppTab = .home
    var showingNotifications = false
    var showingSettings = false
}
