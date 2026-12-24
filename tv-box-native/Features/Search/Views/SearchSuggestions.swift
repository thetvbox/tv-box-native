import SwiftUI
import TVBoxCore
import TVBoxSearch

/// What the empty search field suggests: recent searches, a few ways to ask in plain words, services, and genres.
struct SearchSuggestions: View {
    let model: SearchModel
    let routes: AppRoutes
    @ScaledMetric(relativeTo: .body) private var logoSize = SearchViewConstants.suggestionLogoSize

    var body: some View {
        if routes.searchQuery.isEmpty, routes.searchTokens.isEmpty {
            if !model.recents.queries.isEmpty {
                Section {
                    ForEach(model.recents.queries, id: \.self) { query in
                        Button {
                            routes.searchQuery = query
                        } label: {
                            row(query) { Image(systemName: SearchViewConstants.Symbol.recent) }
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
                        row(example) { Image(systemName: SearchViewConstants.Symbol.example) }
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
        String(localized: "New horror shows"), String(localized: "Short British mysteries"), String(localized: "Something like The Bear"),
        String(localized: "Shows with Pedro Pascal")
    ]

    @ViewBuilder private func facets(_ title: LocalizedStringKey, _ facets: [SearchFacet]) -> some View {
        if !facets.isEmpty {
            Section(title) {
                ForEach(facets) { facet in
                    Button {
                        routes.searchTokens.append(facet)
                    } label: {
                        row(facet.title) { icon(facet) }
                    }
                }
            }
        }
    }

    /// Every icon takes a logo's width, so all the words line up.
    private func row(_ title: String, @ViewBuilder icon: () -> some View) -> some View {
        Label {
            Text(title)
        } icon: {
            icon().frame(width: logoSize)
        }
    }

    /// A service's own logo, as everywhere else services are listed, or the genre's symbol.
    @ViewBuilder private func icon(_ facet: SearchFacet) -> some View {
        if case .platform(let service) = facet, let logo = model.logo(of: service) {
            ProviderLogo(path: logo, size: logoSize, cornerRadius: SearchViewConstants.suggestionLogoCorner)
        } else {
            Image(systemName: facet.symbol)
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
