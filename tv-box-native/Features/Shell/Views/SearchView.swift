import SwiftUI
import TVBoxDesignSystem

/// The Search tab; results and filters arrive in Phase 4.
struct SearchView: View {
    @State private var query = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                Group {
                    if query.isEmpty {
                        ComingSoonView(message: "Find any show, browse what's trending, and filter by platform or genre.")
                    } else {
                        ContentUnavailableView.search(text: query)
                    }
                }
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
