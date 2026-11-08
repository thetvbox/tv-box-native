import SwiftUI
import TVBoxCore

/// The Activity tab; the group feed arrives in Phase 6.
struct ActivityView: View {
    let bell: NotificationsBellButton

    var body: some View {
        NavigationStack {
            ComingSoonView(message: "See what the people you follow finished, rated, and are watching now.")
                .navigationTitle("Activity")
                .accessibilityIdentifier(AccessibilityID.Activity.screen)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { bell }
                }
        }
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.ready))
    return ActivityView(bell: NotificationsBellButton(notifications: environment.notifications, routes: environment.routes))
}
