import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// The Search tab: services' charts, trending, services, and genres to browse, TMDB's matches as the member types, and filters.
struct SearchView: View {
    let user: AppUser
    let data: DataServices
    let routes: AppRoutes
    @State private var model: SearchModel
    @State private var picks: PicksModel
    @State private var attempt = 0
    @State private var showingCamera = false
    /// Where the page is scrolled, put back at the top whenever it turns into another page.
    @State private var scroll = ScrollPosition(edge: .top)
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.imagePipeline) private var artwork
    @Namespace private var zoom

    init(user: AppUser, data: DataServices, routes: AppRoutes) {
        self.user = user
        self.data = data
        self.routes = routes
        let recents = RecentSearches(defaults: data.preferences, userID: user.id)
        _model = State(initialValue: SearchModel(services: data.search, recents: recents, interpreter: data.interpreter))
        let library = data.members.library(for: user.id)
        _picks = State(initialValue: PicksModel(services: data.search, library: library, defaults: data.preferences))
    }

    private var filters: [SearchFacet] { routes.searchTokens }

    private var library: UserLibrary {
        data.members.library(for: user.id)
    }

    /// What a browse depends on: the filters, whether the member is typing instead, and retries.
    private var browseKey: BrowseKey {
        BrowseKey(filterIDs: filters.map(\.id), isTyping: !routes.searchQuery.isEmpty, attempt: attempt)
    }

    /// Suggestions are for an empty field: recent searches, services, and genres.
    private var suggesting: Bool {
        routes.searchQuery.isEmpty && routes.searchTokens.isEmpty
    }

    /// Which page the scroll view shows: the browse page, a genre or service's shows, or matches for what's typed.
    private var page: SearchPage {
        SearchPage(filterIDs: filters.map(\.id), isSearching: model.isSearching)
    }

    var body: some View {
        @Bindable var routes = routes
        NavigationStack(path: $routes.searchPath) {
            ScrollView {
                content
                    .padding(.bottom, Metrics.spacingLarge)
            }
            .scrollPosition($scroll)
            // A new page opens at its top instead of where the last one was scrolled to; one scroll view keeps the filter sheet open.
            .onChange(of: page) { scroll.scrollTo(edge: .top) }
            .navigationTitle("Search")
            // On iPad the tab bar already names the page, over a search field that never leaves.
            .toolbarTitleDisplayMode(.inlineLarge)
            .searchFieldButton(
                "Find a Show with the Camera", systemImage: SearchViewConstants.Symbol.camera, identifier: AccessibilityID.Search.camera,
                isShown: suggesting
            ) { showingCamera = true }
            .accessibilityIdentifier(AccessibilityID.Search.screen)
            .navigationDestination(for: ShowRoute.self) { route in
                ShowDetailView(route: route, user: user, library: data.members.library(for: user.id), services: data.showDetail)
                    .navigationTransition(.zoom(sourceID: zoomSource(of: route), in: zoom))
            }
        }
        .searchable(
            text: $routes.searchQuery,
            tokens: $routes.searchTokens,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text("Shows, people, and more")
        ) { token in
            Label(token.name, systemImage: token.symbol)
        }
        .searchSuggestions { SearchSuggestions(model: model, routes: routes) }
        .dismissesLingeringSuggestions(when: !suggesting, in: sizeClass)
        .onSubmit(of: .search) { model.recents.remember(routes.searchQuery) }
        .onChange(of: routes.searchPath.count) { old, new in
            guard new > old, model.isSearching else { return }
            model.recents.remember(model.searchedQuery)
        }
        .task { await model.loadTrending() }
        .task { await model.loadFacets() }
        .task { await model.loadCharts() }
        .task(id: model.pickSources) {
            guard let sources = model.pickSources else { return }
            await picks.load(from: sources)
        }
        .task(id: SearchKey(query: routes.searchQuery, attempt: attempt)) { await model.search(routes.searchQuery) }
        .task(id: browseKey) {
            guard routes.searchQuery.isEmpty else { return }
            await model.browse(filters)
        }
        .task(id: model.pool.map(\.id)) { await model.resolvePlatforms() }
        .task { await library.loadStatuses() }
        .fullScreenCover(isPresented: $showingCamera) {
            ShowCameraView(model: data.members.camera(artwork: artwork ?? ImagePipeline())) { show in
                routes.searchPath.append(ShowRoute(id: show.id, name: show.name, posterPath: show.posterPath))
            }
        }
        .errorAlert(message: library.watchlist.errorMessage, dismiss: library.watchlist.dismissError)
        .undoToast(library.undo)
    }

    @ViewBuilder private var content: some View {
        if model.isSearching {
            SearchResults(model: model, routes: routes, library: library, user: user, zoom: zoom) { attempt += 1 }
        } else if filters.isEmpty {
            SearchHome(model: model, picks: picks, zoom: zoom, library: library, userID: user.id) { facet in
                routes.searchTokens.append(facet)
            } onRetry: {
                Task { await model.loadTrending() }
            }
        } else {
            SearchBrowsing(model: model, routes: routes, library: library, user: user, zoom: zoom) { attempt += 1 }
        }
    }

    /// The poster a show's page zooms out of: the one tapped, or its place in the grid.
    private func zoomSource(of route: ShowRoute) -> String {
        route.zoomSource ?? SearchViewConstants.zoom(SearchViewConstants.gridSection, route.id)
    }
}

private struct BrowseKey: Equatable {
    let filterIDs: [String]
    let isTyping: Bool
    let attempt: Int

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.filterIDs == rhs.filterIDs && lhs.isTyping == rhs.isTyping && lhs.attempt == rhs.attempt
    }
}

private struct SearchPage: Equatable {
    let filterIDs: [String]
    let isSearching: Bool

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.filterIDs == rhs.filterIDs && lhs.isSearching == rhs.isSearching
    }
}

private struct SearchKey: Equatable {
    let query: String
    let attempt: Int

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.query == rhs.query && lhs.attempt == rhs.attempt
    }
}

#Preview {
    let environment = PreviewSamples.environment(.ready)
    SearchView(user: PreviewSamples.user, data: environment.data, routes: environment.routes)
}
