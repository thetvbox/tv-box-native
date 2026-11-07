import SwiftUI
import TVBoxDesignSystem

/// The Search tab; results and filters arrive in Phase 4.
struct SearchView: View {
    @State private var query = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                ComingSoonView(message: "Find any show, browse what's trending, and filter by platform or genre.")
                    .padding(.vertical, Metrics.spacingLarge)
            }
            .navigationTitle("Search")
            .accessibilityIdentifier(AccessibilityID.Search.screen)
        }
        .searchable(text: $query, prompt: Text("Shows"))
    }
}

#Preview {
    SearchView()
}
