import SwiftUI
import TVBoxDesignSystem

/// Shown when the account lookup fails, with a retry and a way out to another account.
struct AccountErrorView: View {
    let message: String
    let onRetry: () -> Void
    let onSignOut: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Couldn't load your account", systemImage: AppSymbols.warning)
        } description: {
            Text(message)
                .foregroundStyle(Palette.secondaryText)
        } actions: {
            Button("Try Again", action: onRetry)
                .prominentActionStyle()
                .accessibilityIdentifier(AccessibilityID.AccountError.retry)
            Button("Sign Out", role: .destructive, action: onSignOut)
                .accessibilityIdentifier(AccessibilityID.AccountError.signOut)
        }
    }
}

#Preview {
    AccountErrorView(message: "The network connection was lost.", onRetry: {}, onSignOut: {})
}
