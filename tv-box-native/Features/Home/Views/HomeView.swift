import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The Home tab: a greeting, the shows in progress as wide cards with their next episode, what airs soon, and the watchlist.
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
            .navigationSubtitle(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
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
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await model.refreshIfStale() }
        }
        .sheet(item: $datePrompt) { card in
            WatchDateSheet(title: "Watched On") { date in
                Task { await model.markNextWatched(showID: card.id, on: .on(date)) }
            }
        }
        .alert("Couldn't Save", isPresented: saveErrorShown, presenting: model.saveError) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
        .sensoryFeedback(.success, trigger: model.markedCount)
        .undoToast(model.undo)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loaded:
            loaded
        case .failed:
            failure
        default:
            NowWatchingPlaceholder()
        }
    }

    private var loaded: some View {
        LazyVStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            if let message = model.loadError {
                ErrorText(message: message, alignment: .leading)
                    .padding(.horizontal, Metrics.spacingMedium)
            }
            let cards = model.cards
            if cards.isEmpty {
                empty
            } else {
                NowWatchingCarousel(cards: cards, zoom: zoom, actions: actions)
            }
            let upcoming = model.upcoming
            if !upcoming.isEmpty {
                ComingUpSection(episodes: upcoming)
            }
            let watchlist = model.watchlist
            if !watchlist.isEmpty {
                WatchlistShelf(items: watchlist, zoom: zoom) { showID in
                    Task { await model.removeFromWatchlist(showID: showID) }
                }
            }
            let lists = model.lists
            if !lists.isEmpty {
                ListsShelf(lists: lists, owner: MemberRoute(id: user.id, username: user.username))
            }
        }
    }

    private var actions: UpNextActions {
        UpNextActions(
            mark: { showID, date in await model.markNextWatched(showID: showID, on: date) },
            chooseDate: { card in datePrompt = card },
            open: { card in routes.homePath.append(.show(ShowRoute(card).zooming(from: HomeViewConstants.cardZoom(card.id)))) },
            hide: { showID in Task { await model.hide(showID: showID) } }
        )
    }

    /// Nothing in progress yet, with the way to a first show; the button sits outside the system view, whose styling pales it.
    private var empty: some View {
        VStack(spacing: Metrics.spacingMedium) {
            ContentUnavailableView {
                Label("Nothing in Progress", systemImage: HomeViewConstants.Symbol.empty)
            } description: {
                Text("Mark an episode watched on any show and it'll show up here.")
            }
            GlassEffectContainer {
                GlassActionButton(title: "Find a Show", systemImage: HomeViewConstants.Symbol.findShow, style: .prominent) {
                    routes.selectedTab = .search
                }
                .accessibilityIdentifier(AccessibilityID.Home.findShow)
            }
            .frame(maxWidth: HomeViewConstants.emptyActionWidth)
        }
    }

    private var failure: some View {
        ContentUnavailableView {
            Label("Couldn't Load Your Shows", systemImage: AppSymbols.warning)
        } description: {
            model.loadError.map { Text($0) } ?? Text("Check your connection and try again.")
        } actions: {
            Button("Try Again") {
                Task { await model.load() }
            }
            .buttonStyle(.glass)
            .accessibilityIdentifier(AccessibilityID.Home.retry)
        }
        .padding(.top, Metrics.spacingScreenTop)
    }

    private var saveErrorShown: Binding<Bool> {
        Binding(get: { model.saveError != nil }, set: { shown in if !shown { model.dismissSaveError() } })
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.watching))
    let user = AppUser.sample()
    HomeView(
        user: user,
        model: environment.data.members.home(for: user.id),
        data: environment.data,
        routes: environment.routes,
        bell: NotificationsBellButton(notifications: environment.notifications, routes: environment.routes)
    )
}
