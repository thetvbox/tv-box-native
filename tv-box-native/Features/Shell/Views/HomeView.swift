import SwiftUI
import TVBoxCore

/// The Home tab; Now Watching and the watchlist arrive in Phase 4.
struct HomeView: View {
    let user: AppUser

    var body: some View {
        NavigationStack {
            ComingSoonView(message: "Now Watching, new episodes, and your watchlist will live here.")
                .navigationTitle(Text("Welcome, \(user.nameForDisplay)"))
                .accessibilityIdentifier(AccessibilityID.Home.screen)
        }
    }
}

#Preview {
    HomeView(user: AppUser.sample())
}
