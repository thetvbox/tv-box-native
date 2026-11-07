import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxNotifications

/// The Home tab; Now Watching and the watchlist arrive in Phase 4.
struct HomeView: View {
    let user: AppUser
    let push: PushModel
    let bell: NotificationsBellButton

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Metrics.spacingLarge) {
                    if push.showsPrompt {
                        PushPromptCard(push: push)
                            .transition(.asymmetric(insertion: .identity, removal: .move(edge: .top).combined(with: .opacity)))
                    }
                    ComingSoonView(message: "Now Watching, new episodes, and your watchlist will live here.")
                }
                .padding(Metrics.spacingMedium)
                .motionSensitiveAnimation(value: push.showsPrompt)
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
        push: environment.push,
        bell: NotificationsBellButton(notifications: environment.notifications, routes: environment.routes)
    )
}
