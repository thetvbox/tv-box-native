import SwiftUI
import TVBoxCore

/// The Profile tab, with Settings behind the gear; stats and lists arrive in Phase 5.
struct ProfileView: View {
    let user: AppUser
    let routes: AppRoutes

    var body: some View {
        NavigationStack {
            ComingSoonView(message: "Your stats, diary, watchlist, lists, and followers will live here.")
                .navigationTitle(user.nameForDisplay)
                .accessibilityIdentifier(AccessibilityID.Profile.screen)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Settings", systemImage: ShellViewConstants.Symbol.settings) {
                            routes.showingSettings = true
                        }
                        .accessibilityIdentifier(AccessibilityID.Profile.settings)
                    }
                }
        }
    }
}

#Preview {
    ProfileView(user: AppUser.sample(), routes: AppRoutes())
}
