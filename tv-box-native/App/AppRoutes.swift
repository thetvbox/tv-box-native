import Observation

/// The sheets the signed-in app can open from anywhere, including from a tapped push or iOS Settings.
@MainActor
@Observable
final class AppRoutes {
    var showingNotifications = false
    var showingSettings = false
}
