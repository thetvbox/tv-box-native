import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch
import TVBoxSocial

/// The Search tab: services' charts, trending, services, and genres to browse, TMDB's matches as the member types, and filters.
struct SearchView: View {
    let user: AppUser
    let data: DataServices
    let routes: AppRoutes
    @State private var model: SearchModel
    @State private var picks: PicksModel
    @State private var finder: FindPeopleModel
    @State private var attempt = 0
    @State private var showingCamera = false
    @State private var stack: PeopleStack
    /// Where the page is scrolled, put back at the top whenever it turns into another page.
    @State private var scroll = ScrollPosition(edge: .top)
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.imagePipeline) private var artwork
    @Environment(\.visit) private var visit
    @Namespace private var zoom

    init(user: AppUser, data: DataServices, routes: AppRoutes) {
        self.user = user
        self.data = data
        self.routes = routes
        let recents = RecentSearches(defaults: data.preferences, userID: user.id)
        _model = State(initialValue: SearchModel(services: data.search, recents: recents, interpreter: data.interpreter))
        let library = data.members.library(for: user.id)
        _picks = State(initialValue: PicksModel(services: data.search, library: library, defaults: data.preferences))
        _finder = State(initialValue: data.members.peopleFinder())
        _stack = State(initialValue: PeopleStack(routes: routes, path: \.searchPath))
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
            .peopleDestinations(user: user, data: data, zoom: zoom)
        }
        .environment(\.peopleStack, stack)
        .searchable(
            text: $routes.searchQuery,
            tokens: $routes.searchTokens,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text("Shows, actors, and more")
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
        .task(id: SearchKey(query: routes.searchQuery, attempt: attempt)) { await search() }
        .task(id: browseKey) {
            guard routes.searchQuery.isEmpty else { return }
            await model.browse(filters)
        }
        .task(id: (model.pool + (model.understood?.guesses ?? [])).map(\.id)) { await model.resolvePlatforms() }
        .task { await library.loadStatuses() }
        .fullScreenCover(isPresented: $showingCamera) {
            ShowCameraView(model: data.members.camera(artwork: artwork ?? ImagePipeline())) { show in
                routes.searchPath.append(.show(ShowRoute(show)))
            }
        }
        .errorAlert(message: library.shelfError, dismiss: library.dismissShelfError)
        .undoToast(library.undo)
    }

    @ViewBuilder private var content: some View {
        if isFindingPeople, let visit {
            VisitorPeople(gate: visit.gate)
        } else if isFindingPeople {
            SearchMembers(user: user, directory: data.members.directory(for: user.id), finder: finder, query: routes.searchQuery)
        } else if model.isSearching {
            SearchResults(model: model, routes: routes, library: library, zoom: zoom) { attempt += 1 }
        } else if filters.isEmpty {
            let members = data.members.trending(for: user.id)
            SearchHome(model: model, picks: picks, members: members, zoom: zoom, library: library) { facet in
                routes.searchTokens.append(facet)
            } onRetry: {
                Task { await model.loadTrending() }
            }
        } else {
            SearchBrowsing(model: model, routes: routes, library: library, zoom: zoom) { attempt += 1 }
        }
    }

    /// An @ before what's typed looks for members rather than shows, as it does everywhere else people write names.
    private var isFindingPeople: Bool {
        routes.searchQuery.trimmed.hasPrefix(SearchViewConstants.memberPrefix)
    }

    private func search() async {
        if isFindingPeople {
            await model.search("")
            await finder.search(routes.searchQuery)
        } else {
            await model.search(routes.searchQuery)
        }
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
