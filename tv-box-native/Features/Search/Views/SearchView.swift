import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// The Search tab: trending shows, TMDB's matches as the member types, and filters by service and genre as search tokens.
struct SearchView: View {
    let user: AppUser
    let data: DataServices
    let routes: AppRoutes
    @State private var model: SearchModel
    @State private var attempt = 0
    @Namespace private var zoom

    init(user: AppUser, data: DataServices, routes: AppRoutes) {
        self.user = user
        self.data = data
        self.routes = routes
        let recents = RecentSearches(defaults: data.preferences, userID: user.id)
        _model = State(initialValue: SearchModel(services: data.search, recents: recents))
    }

    private var filters: [SearchFacet] { routes.searchTokens }

    private var library: UserLibrary {
        data.members.library(for: user.id)
    }

    /// What a browse depends on: the filters, whether the member is typing instead, and retries.
    private var browseKey: BrowseKey {
        BrowseKey(filterIDs: filters.map(\.id), isTyping: !routes.searchQuery.isEmpty, attempt: attempt)
    }

    var body: some View {
        @Bindable var routes = routes
        NavigationStack(path: $routes.searchPath) {
            ScrollView {
                content
                    .padding(.horizontal, Metrics.spacingMedium)
                    .padding(.bottom, Metrics.spacingLarge)
            }
            .navigationTitle("Search")
            .accessibilityIdentifier(AccessibilityID.Search.screen)
            .navigationDestination(for: ShowRoute.self) { route in
                ShowDetailView(route: route, user: user, library: data.members.library(for: user.id), services: data.showDetail)
                    .navigationTransition(.zoom(sourceID: route.id, in: zoom))
            }
        }
        .searchable(
            text: $routes.searchQuery,
            tokens: $routes.searchTokens,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text("Shows")
        ) { token in
            Label(token.name, systemImage: token.symbol)
        }
        .searchSuggestions { SearchSuggestions(model: model, routes: routes) }
        .onSubmit(of: .search) { model.recents.remember(routes.searchQuery) }
        .onChange(of: routes.searchPath.count) { old, new in
            guard new > old, model.isSearching else { return }
            model.recents.remember(model.searchedQuery)
        }
        .task { await model.loadTrending() }
        .task { await model.loadFacets() }
        .task(id: SearchKey(query: routes.searchQuery, attempt: attempt)) { await model.search(routes.searchQuery) }
        .task(id: browseKey) {
            guard routes.searchQuery.isEmpty else { return }
            await model.browse(filters)
        }
        .task(id: model.pool.map(\.id)) { await model.resolvePlatforms() }
        .task { await library.loadStatuses() }
        .alert("Couldn't Save", isPresented: watchlistErrorShown, presenting: library.watchlist.errorMessage) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
        .undoToast(library.undo)
    }

    @ViewBuilder private var content: some View {
        if model.isSearching {
            results
        } else if filters.isEmpty {
            trending
        } else {
            browsing
        }
    }

    @ViewBuilder private var trending: some View {
        switch model.trendingPhase {
        case .failed:
            failure { Task { await model.loadTrending() } }
        case .loaded:
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                header(Text("Trending This Week"))
                grid(model.trending)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(AccessibilityID.Search.trending)
            }
        default:
            loading
        }
    }

    @ViewBuilder private var results: some View {
        switch model.resultsPhase {
        case .failed:
            failure { attempt += 1 }
        case .loaded where model.results.isEmpty:
            ContentUnavailableView.search(text: model.searchedQuery)
        case .loaded:
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                header(Text("^[\(model.results.count) Show](inflect: true)"))
                filtered(identifier: AccessibilityID.Search.results)
            }
        default:
            loading
        }
    }

    @ViewBuilder private var browsing: some View {
        switch model.browsePhase {
        case .failed:
            failure { attempt += 1 }
        case .loaded:
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                header(browseTitle)
                filtered(identifier: AccessibilityID.Search.browse)
            }
        default:
            loading
        }
    }

    /// The pool narrowed by the filters, or a way out when nothing matches them.
    @ViewBuilder private func filtered(identifier: String) -> some View {
        let shows = model.shows(filteredBy: filters)
        if model.isResolvingPlatforms(for: filters) {
            loading
        } else if shows.isEmpty {
            ContentUnavailableView {
                Label("No Matching Shows", systemImage: SearchViewConstants.Symbol.filter)
            } description: {
                Text("No shows here match those filters.")
            } actions: {
                Button("Clear Filters") { routes.searchTokens = [] }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier(AccessibilityID.Search.clearFilters)
            }
        } else {
            grid(shows)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(identifier)
        }
    }

    private var browseTitle: Text {
        let services = filters.compactMap { filter -> String? in
            if case .platform(let name) = filter { name } else { nil }
        }
        guard !services.isEmpty else { return Text("Popular Shows") }
        return Text("Popular on \(services.formatted(.list(type: .and)))")
    }

    /// A section's heading, with the filter menu beside it once there is something to filter.
    private func header(_ title: Text) -> some View {
        @Bindable var routes = routes
        let options = model.options(for: filters)
        return HStack(alignment: .firstTextBaseline) {
            SectionTitle(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !options.isEmpty || !filters.isEmpty {
                SearchFilterMenu(options: options, filters: $routes.searchTokens)
            }
        }
    }

    private func grid(_ shows: [TmdbShowSummary]) -> some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: ShowsViewConstants.gridMinimumWidth), spacing: Metrics.spacingSmall, alignment: .top)],
            spacing: Metrics.spacingMedium
        ) {
            ForEach(shows) { show in
                NavigationLink(value: ShowRoute(show)) {
                    ShowPosterCard(show: show)
                        .matchedTransitionSource(id: show.id, in: zoom)
                }
                .buttonStyle(.plain)
                .contextMenu { SearchPosterMenu(show: show, library: library, userID: user.id) }
                .transition(.opacity.combined(with: .scale(scale: SearchViewConstants.appearingScale)))
            }
        }
        .motionSensitiveAnimation(.snappy, value: shows.map(\.id))
    }

    private var watchlistErrorShown: Binding<Bool> {
        Binding(get: { library.watchlist.errorMessage != nil }, set: { shown in if !shown { library.watchlist.dismissError() } })
    }

    private var loading: some View {
        ProgressView()
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .padding(.top, Metrics.spacingScreenTop)
    }

    private func failure(retry: @escaping () -> Void) -> some View {
        ContentUnavailableView {
            Label("Couldn't Load Shows", systemImage: AppSymbols.warning)
        } description: {
            model.errorMessage.map { Text($0) } ?? Text("Check your connection and try again.")
        } actions: {
            Button("Try Again", action: retry)
                .buttonStyle(.glass)
                .accessibilityIdentifier(AccessibilityID.Search.retry)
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
