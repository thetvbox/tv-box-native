import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem

/// Placeholder for the real TabView shell.
struct MainPlaceholderView: View {
    let user: AppUser
    let authModel: AuthModel

    var body: some View {
        VStack(spacing: Metrics.spacingMedium) {
            Text("Welcome, \(user.nameForDisplay)")
                .font(.title2.bold())
                .accessibilityIdentifier(AccessibilityID.Home.welcome)
            GlassActionButton(title: "Sign Out") {
                Task { await authModel.signOut() }
            }
            .accessibilityIdentifier(AccessibilityID.Home.signOut)
            .frame(maxWidth: Metrics.formMaxWidth)
            .padding(.horizontal, Metrics.spacingLarge)
        }
    }
}

#Preview {
    MainPlaceholderView(user: AppUser.sample(), authModel: AuthModel())
}
