import SwiftUI

/// The Search tab; results and filters arrive in Phase 4.
struct SearchView: View {
    @State private var query = ""

    var body: some View {
        NavigationStack {
            ComingSoonView(message: "Find any show, browse what's trending, and filter by platform or genre.")
                .navigationTitle("Search")
                .accessibilityIdentifier(AccessibilityID.Search.screen)
        }
        .searchable(text: $query, prompt: Text("Shows"))
    }
}

#Preview {
    SearchView()
}
