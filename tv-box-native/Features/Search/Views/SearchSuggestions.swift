import SwiftUI
import TVBoxCore
import TVBoxSearch

/// What the empty search field suggests: recent searches, the region's most popular services, and every genre, each one tap away.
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
            facets("Streaming Services", model.popularPlatforms.map(SearchFacet.platform))
            facets("Genres", model.genres.map(SearchFacet.genre))
        }
    }

    @ViewBuilder private func facets(_ title: LocalizedStringKey, _ facets: [SearchFacet]) -> some View {
        if !facets.isEmpty {
            Section(title) {
                ForEach(facets) { facet in
                    Button {
                        routes.searchTokens.append(facet)
                    } label: {
                        Label(facet.name, systemImage: facet.symbol)
                    }
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var model = SearchModel(
        services: AppEnvironment(mode: .uiTest(.watching)).data.search,
        recents: RecentSearches(userID: AppUser.sample().id)
    )
    let environment = AppEnvironment(mode: .uiTest(.watching))
    NavigationStack {
        List { SearchSuggestions(model: model, routes: environment.routes) }
    }
    .task { await model.loadFacets() }
}
