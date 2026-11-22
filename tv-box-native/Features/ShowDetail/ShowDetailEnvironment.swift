import SwiftUI

extension EnvironmentValues {
    /// Blurs the stills and synopses of episodes after the next one to watch, as chosen in Settings.
    @Entry var hidesSpoilers = false
    /// Where the signed-in app is, for a show page to open Search; unset in previews, which have no Search to open.
    @Entry var appRoutes: AppRoutes?
}
