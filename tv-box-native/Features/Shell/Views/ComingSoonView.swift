import SwiftUI

/// Fills a tab whose screen isn't built yet.
struct ComingSoonView: View {
    let message: LocalizedStringKey

    var body: some View {
        ContentUnavailableView {
            Label("Coming soon", systemImage: ShellViewConstants.Symbol.comingSoon)
        } description: {
            Text(message)
        }
    }
}

#Preview {
    ComingSoonView(message: "Something good is on the way.")
}
