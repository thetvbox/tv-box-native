import SwiftUI
import TVBoxDesignSystem

/// The system's empty-state layout for a screen that couldn't load: what failed, why, and Try Again.
struct LoadFailureView: View {
    let title: LocalizedStringKey
    let message: String?
    let retryID: String
    let retry: () async -> Void

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: AppSymbols.warning)
        } description: {
            (message.map { Text($0) } ?? Text("Check your connection and try again."))
                .foregroundStyle(Palette.secondaryText)
        } actions: {
            Button("Try Again") { Task { await retry() } }
                .prominentActionStyle()
                .accessibilityIdentifier(retryID)
        }
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    LoadFailureView(title: "Couldn't Load Your Shows", message: nil, retryID: "") {}
}
