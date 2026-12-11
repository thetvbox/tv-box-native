import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The Home tab: every show in progress at once as a grid of tiles, what airs soon, what's caught up, then the watchlist and lists.
struct HomeView: View {
    let user: AppUser
    let model: HomeModel
    let data: DataServices
    let routes: AppRoutes
    let bell: NotificationsBellButton
    @State private var datePrompt: UpNextCard?
    @State private var stack: PeopleStack
    @Namespace private var zoom
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.openURL) private var openURL

    init(user: AppUser, model: HomeModel, data: DataServices, routes: AppRoutes, bell: NotificationsBellButton) {
        self.user = user
        self.model = model
        self.data = data
        self.routes = routes
        self.bell = bell
        _stack = State(initialValue: PeopleStack(routes: routes, path: \.homePath))
    }

    var body: some View {
        @Bindable var routes = routes
        NavigationStack(path: $routes.homePath) {
            ScrollView {
                content
                    .padding(.top, Metrics.spacingXSmall)
                    .padding(.bottom, Metrics.spacingLarge)
            }
            .navigationTitle(typeSize.isAccessibilitySize ? model.greeting.title : model.greeting.title(name: user.nameForDisplay))
            .adaptiveNavigationSubtitle(subtitle)
            .accessibilityIdentifier(AccessibilityID.Home.screen)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { bell }
            }
            .refreshable { await model.refresh() }
            .peopleDestinations(user: user, data: data, zoom: zoom)
        }
        .environment(\.peopleStack, stack)
        .task { await model.load() }
        .task(id: model.enrichmentKey) { await model.enrich() }
        // Initial too: unlocking the app brings Home back already active, and a stale Home should catch up then.
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            Task { await model.refreshIfStale() }
        }
        .sheet(item: $datePrompt) { card in
            WatchDateSheet(title: "Watched On") { date in
                Task { await model.markNextWatched(showID: card.id, on: .on(date)) }
            }
        }
        .errorAlert(message: model.saveError, dismiss: model.dismissSaveError)
        .sensoryFeedback(.success, trigger: model.markedCount)
        .undoToast(model.undo)
    }

    private var content: some View {
        PhasedContent(phase: model.phase, failure: failure) { loaded(model.sections) } placeholder: { HomePlaceholder() }
    }

    private func loaded(_ sections: HomeSections) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            if let message = model.loadError {
                ErrorText(message: message, alignment: .leading)
                    .padding(.horizontal, Metrics.spacingMedium)
            }
            if sections.cards.isEmpty {
                empty
            } else if model.isSettling {
                // Shows kept from last launch wait here until each one's place is known, instead of landing and then moving.
                HomePlaceholder()
            } else {
                WatchingSections(sections: sections, zoom: zoom, actions: actions)
            }
            let watchlist = model.watchlist
            if !watchlist.isEmpty {
                HomeWatchlistSection(items: watchlist, zoom: zoom) { showID in
                    Task { await model.removeFromWatchlist(showID: showID) }
                }
            }
            let lists = model.lists
            if !lists.isEmpty {
                HomeListsSection(lists: lists, owner: MemberRoute(id: user.id, username: user.username))
            }
        }
        .motionSensitiveAnimation(.snappy, value: sections.cards.map(\.id))
    }

    /// "3 shows · 1 new episode" under the greeting, short enough to stay whole at large text sizes; the date until there are shows.
    private var subtitle: Text {
        let cards = model.phase == .loaded ? model.cards : []
        guard !cards.isEmpty else { return Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day()) }
        let watching = Text("^[\(cards.count) show](inflect: true)")
        let fresh = cards.count(where: \.hasNewEpisode)
        guard fresh > 0 else { return watching }
        return Text("\(watching) · \(Text("^[\(fresh) new episode](inflect: true)"))")
    }

    private var actions: UpNextActions {
        .home(model: model, data: data, openURL: openURL) { card in
            routes.homePath.append(.show(ShowRoute(card).zooming(from: HomeViewConstants.cardZoom(card.id))))
        } chooseDate: { card in
            datePrompt = card
        }
    }

    /// Nothing in progress yet, with the way to a first show; the button sits outside the system view, whose styling pales it.
    private var empty: some View {
        VStack(spacing: Metrics.spacingMedium) {
            ContentUnavailableView {
                Label("Nothing in Progress", systemImage: HomeViewConstants.Symbol.empty)
            } description: {
                Text("Mark an episode watched on any show and it'll show up here.")
            }
            AdaptiveGlassGroup {
                GlassActionButton(title: "Find a Show", systemImage: HomeViewConstants.Symbol.findShow, style: .prominent) {
                    routes.selectedTab = .search
                }
                .accessibilityIdentifier(AccessibilityID.Home.findShow)
            }
            .frame(maxWidth: HomeViewConstants.emptyActionWidth)
        }
    }

    private var failure: some View {
        LoadFailureView(title: "Couldn't Load Your Shows", message: model.loadError, retryID: AccessibilityID.Home.retry) {
            await model.load()
        }
        .padding(.top, Metrics.spacingScreenTop)
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    let user = PreviewSamples.user
    HomeView(
        user: user,
        model: environment.data.members.home(for: user.id),
        data: environment.data,
        routes: environment.routes,
        bell: NotificationsBellButton(notifications: environment.notifications, routes: environment.routes)
    )
}
