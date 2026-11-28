import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The Home tab: the show watched last as a wide card, every other show's next episode as a row, what airs soon, and the watchlist.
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
        PhasedContent(phase: model.phase, failure: failure) { loaded } placeholder: { HomePlaceholder() }
    }

    private var loaded: some View {
        LazyVStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            if let message = model.loadError {
                ErrorText(message: message, alignment: .leading)
                    .padding(.horizontal, Metrics.spacingMedium)
            }
            if model.cards.isEmpty {
                empty
            } else {
                if let featured = model.featured {
                    UpNextCardView(card: featured, zoom: zoom, actions: actions)
                        .padding(.horizontal, Metrics.spacingMedium)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier(AccessibilityID.Home.nowWatching)
                }
                if !model.upNextRows.isEmpty {
                    UpNextSection(title: "Up Next", cards: model.upNextRows, zoom: zoom, actions: actions)
                }
            }
            let upcoming = model.upcoming
            if !upcoming.isEmpty {
                ComingUpSection(episodes: upcoming)
            }
            if !model.waiting.isEmpty {
                UpNextSection(title: "Waiting for New Episodes", cards: model.waiting, zoom: zoom, actions: actions)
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
        .motionSensitiveAnimation(.snappy, value: model.cards.map(\.id))
    }

    private var actions: UpNextActions {
        UpNextActions(
            mark: { showID, date in await model.markNextWatched(showID: showID, on: date) },
            chooseDate: { card in datePrompt = card },
            open: { card in routes.homePath.append(.show(ShowRoute(card).zooming(from: HomeViewConstants.cardZoom(card.id)))) },
            play: { card in Task { await play(card) } },
            hide: { showID in Task { await model.hide(showID: showID) } }
        )
    }

    /// Opens the show in the app of the service it streams on, or its page here when no app link is known.
    private func play(_ card: UpNextCard) async {
        let links = (try? await data.guide.links(showID: card.id, region: data.region)) ?? []
        if let link = WatchLink.preferred(links, streamingOn: card.provider?.name) {
            openURL(link.playURL)
        } else {
            routes.homePath.append(.show(ShowRoute(card)))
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
