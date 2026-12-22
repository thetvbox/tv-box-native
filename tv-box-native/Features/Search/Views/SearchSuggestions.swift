import SwiftUI
import TVBoxCore
import TVBoxSearch

/// What the empty search field suggests: recent searches, a few ways to ask in plain words, services, and genres.
struct SearchSuggestions: View {
    let model: SearchModel
    let routes: AppRoutes

    var body: some View {
        if routes.searchQuery.isEmpty, routes.searchTokens.isEmpty {
            if !model.recents.queries.isEmpty {
                Section {
                    ForEach(model.recents.queries, id: \.self) { query in
                        Button {
                            routes.searchQuery = query
                        } label: {
                            Label(query, systemImage: SearchViewConstants.Symbol.recent)
                        }
                    }
                } header: {
                    HStack {
                        Text("Recent")
                        Spacer()
                        Button("Clear") { model.recents.clear() }
                            .accessibilityIdentifier(AccessibilityID.Search.clearRecents)
                    }
                }
            }
            Section("Try Searching For") {
                ForEach(Array(Self.examples.enumerated()), id: \.offset) { index, example in
                    Button {
                        routes.searchQuery = example
                    } label: {
                        Label(example, systemImage: SearchViewConstants.Symbol.example)
                    }
                    .accessibilityIdentifier(AccessibilityID.Search.example(index))
                }
            }
            facets("Streaming Services", model.popularPlatforms.map(SearchFacet.platform))
            facets("Genres", model.genres.map(SearchFacet.genre))
        }
    }

    /// Searches that show the field takes more than titles; each is one the app understands on every device.
    private static let examples = [
        String(localized: "New horror shows"), String(localized: "Short British mysteries"), String(localized: "Something like The Bear")
    ]

    @ViewBuilder private func facets(_ title: LocalizedStringKey, _ facets: [SearchFacet]) -> some View {
        if !facets.isEmpty {
            Section(title) {
                ForEach(facets) { facet in
                    Button {
                        routes.searchTokens.append(facet)
                    } label: {
                        Label(facet.title, systemImage: facet.symbol)
                    }
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    let environment = PreviewSamples.environment()
    NavigationStack {
        List { SearchSuggestions(model: model, routes: environment.routes) }
    }
    .task { await model.loadFacets() }
}
