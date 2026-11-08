import SwiftUI
import TVBoxCore
import TVBoxDesignSystem

/// The Home tab; Now Watching and the watchlist arrive in Phase 4.
struct HomeView: View {
    let user: AppUser
    let bell: NotificationsBellButton

    var body: some View {
        NavigationStack {
            ScrollView {
                ComingSoonView(message: "Now Watching, new episodes, and your watchlist will live here.")
                    .padding(Metrics.spacingMedium)
            }
            .navigationTitle(Text("Welcome, \(user.nameForDisplay)"))
            .accessibilityIdentifier(AccessibilityID.Home.screen)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { bell }
            }
        }
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.ready))
    return HomeView(
        user: AppUser.sample(),
        bell: NotificationsBellButton(notifications: environment.notifications, routes: environment.routes)
    )
}
