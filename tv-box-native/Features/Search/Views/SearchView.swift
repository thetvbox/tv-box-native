import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// The Search tab: this week's trending shows, then TMDB's matches as the member types; a poster zooms into Show Detail.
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
        _model = State(initialValue: SearchModel(tmdb: data.tmdb))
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
                ShowDetailView(route: route, user: user, library: data.libraries.library(for: user.id), services: data.showDetail)
                    .navigationTransition(.zoom(sourceID: route.id, in: zoom))
            }
        }
        .searchable(text: $routes.searchQuery, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Shows"))
        .task { await model.loadTrending() }
        .task(id: [routes.searchQuery, String(attempt)]) { await model.search(routes.searchQuery) }
    }

    @ViewBuilder private var content: some View {
        if model.isSearching {
            results
        } else {
            trending
        }
    }

    @ViewBuilder private var trending: some View {
        switch model.trendingPhase {
        case .failed:
            failure { Task { await model.loadTrending() } }
        case .loaded:
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                SectionTitle("Trending This Week")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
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
            grid(model.results)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(AccessibilityID.Search.results)
        default:
            loading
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
            }
        }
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

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.ready))
    SearchView(user: AppUser.sample(), data: environment.data, routes: environment.routes)
}
