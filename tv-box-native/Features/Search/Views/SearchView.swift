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
    @State private var importing = false
    @Environment(\.imagePipeline) private var artwork
    @State private var model: SearchModel
    @State private var picks: PicksModel
    @State private var attempt = 0
    /// Where the page is scrolled, put back at the top whenever it turns into another page.
    @State private var scroll = ScrollPosition(edge: .top)
    @Environment(\.horizontalSizeClass) private var sizeClass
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
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add from a Photo or File", systemImage: SearchViewConstants.Symbol.fromPicture) { importing = true }
                        .accessibilityIdentifier(AccessibilityID.ImportHistory.openFromSearch)
                }
            }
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
            prompt: Text("Shows and genres")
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
        .errorAlert(message: library.watchlist.errorMessage, dismiss: library.watchlist.dismissError)
        .undoToast(library.undo)
        .sheet(isPresented: $importing) {
            ImportHistoryView(model: data.members.importer(for: user.id, artwork: artwork ?? ImagePipeline()))
        }
    }

    @ViewBuilder private var content: some View {
        if model.isSearching {
            results.padding(.horizontal, Metrics.spacingMedium)
        } else if filters.isEmpty {
            SearchHome(model: model, picks: picks, zoom: zoom, library: library, userID: user.id) { facet in
                routes.searchTokens.append(facet)
            } onRetry: {
                Task { await model.loadTrending() }
            }
        } else {
            browsing.padding(.horizontal, Metrics.spacingMedium)
        }
    }

    /// The poster a show's page zooms out of: the one tapped, or its place in the grid.
    private func zoomSource(of route: ShowRoute) -> String {
        route.zoomSource ?? SearchViewConstants.zoom(SearchViewConstants.gridSection, route.id)
    }

    @ViewBuilder private var results: some View {
        if model.isThinking {
            SearchThinking()
            loading
        } else {
            switch model.resultsPhase {
            case .failed:
                failure { attempt += 1 }
            case .loaded where model.understood == nil && model.results.isEmpty:
                ContentUnavailableView.search(text: model.searchedQuery)
            // The last matches stay while the next ones load, as in the App Store, so the grid changes once instead of blinking.
            case .loading where !model.pool.isEmpty, .loaded:
                found
            default:
                loading
            }
        }
    }

    /// Titles holding the words first when the search asked for more than a title, then everything it found.
    private var found: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
            if !model.titleMatches.isEmpty {
                SearchPosterShelf(
                    title: Text("Titles"), section: SearchViewConstants.titlesSection, shows: model.titleMatches,
                    expected: model.titleMatches.count, model: model, zoom: zoom, library: library, userID: user.id
                )
                .padding(.horizontal, -Metrics.spacingMedium)
                .accessibilityIdentifier(AccessibilityID.Search.titles)
            }
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                header(Text("^[\(model.shows(filteredBy: filters).count) Show](inflect: true)"))
                if let understood = model.understood { SearchNotes(understood: understood) }
                filtered(identifier: AccessibilityID.Search.results)
            }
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
                Text(filters.isEmpty ? "Nothing fits all of that. Take something off above." : "No shows here match those filters.")
                    .foregroundStyle(Palette.secondaryText)
            } actions: {
                if !filters.isEmpty {
                    Button("Clear Filters") { routes.searchTokens = [] }
                        .secondaryActionStyle()
                        .accessibilityIdentifier(AccessibilityID.Search.clearFilters)
                }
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

    /// A section's heading over the filters on, with Clear All first and the Filter button that opens the rest.
    private func header(_ title: Text) -> some View {
        @Bindable var routes = routes
        let options = model.options(for: filters)
        return VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            SectionHeader(title)
            let terms = model.isSearching ? model.understood?.terms ?? [] : []
            if !options.isEmpty || !filters.isEmpty || !terms.isEmpty {
                SearchFilterBar(model: model, filters: $routes.searchTokens, terms: terms) { term in
                    Task { await model.remove(term) }
                }
            }
        }
    }

    private func grid(_ shows: [TmdbShowSummary]) -> some View {
        PosterGrid(rowSpacing: Metrics.spacingMedium) {
            ForEach(Array(shows.enumerated()), id: \.element.id) { index, show in
                let source = SearchViewConstants.zoom(SearchViewConstants.gridSection, show.id)
                NavigationLink(value: ShowRoute(show).zooming(from: source)) {
                    ShowPosterCard(show: show, provider: model.badges[show.id])
                        .matchedTransitionSource(id: source, in: zoom)
                }
                .buttonStyle(.pressable)
                .contextMenu { SearchPosterMenu(show: show, library: library, userID: user.id) }
                .shelfEntrance(at: index)
            }
        }
        .motionSensitiveAnimation(Motion.entrance, value: shows.map(\.id))
    }

    /// Placeholder posters in the grid's own layout, so the shows land where they were waited for.
    private var loading: some View {
        PosterGrid(rowSpacing: Metrics.spacingMedium) {
            ForEach(0..<SearchViewConstants.gridPlaceholders, id: \.self) { _ in
                PosterCardPlaceholder()
            }
        }
        .placeholderBreathing()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Loading"))
        .accessibilityIdentifier(AccessibilityID.Search.loading)
    }

    private func failure(retry: @escaping () -> Void) -> some View {
        LoadFailureView(title: "Couldn't Load Shows", message: model.errorMessage, retryID: AccessibilityID.Search.retry) { retry() }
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
