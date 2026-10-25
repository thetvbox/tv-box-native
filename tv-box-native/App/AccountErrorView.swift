import SwiftUI
import TVBoxDesignSystem

/// Shown when the account lookup fails, with a retry action.
struct AccountErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Couldn't load your account", systemImage: AppSymbols.warning)
        } description: {
            Text(message)
        } actions: {
            Button("Try Again", action: onRetry)
                .buttonStyle(.glassProminent)
        }
    }
}

#Preview {
    AccountErrorView(message: "The network connection was lost.") {}
}
