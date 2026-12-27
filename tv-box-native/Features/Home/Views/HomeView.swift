import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome
import TVBoxShowDetail

/// The Home tab: every show in progress at once as a grid of tiles, what airs soon, what's caught up, then the watchlist and lists.
struct HomeView: View {
    let user: AppUser
    let model: HomeModel
    let data: DataServices
    let routes: AppRoutes
    let bell: NotificationsBellButton
    @State private var datePrompt: UpNextCard?
    /// The show whose watcher is saying where they are in it.
    @State private var partway: UpNextCard?
    /// Counts the shows started from an empty Home, so each one gets a confirming haptic.
    @State private var startedCount = 0
    @State private var stack: PeopleStack
    /// How wide the page is, for picking a greeting that fits beside the bell.
    @State private var width = CGFloat.infinity
    @Namespace private var zoom
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.openURL) private var openURL
    @Environment(\.pageMargin) private var pageMargin
    @Environment(\.imagePipeline) private var pipeline
    @Environment(\.displayScale) private var displayScale
    @Environment(\.horizontalSizeClass) private var sizeClass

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
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .navigationTitle(title)
            .titleBesideButtons()
            .accessibilityIdentifier(AccessibilityID.Home.screen)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { bell }
            }
            .pullToRefresh { await model.refresh() }
            .peopleDestinations(user: user, data: data, zoom: zoom)
        }
        .environment(\.peopleStack, stack)
        .task { await model.load() }
        .task(id: model.enrichmentKey) {
            await model.enrich()
            await readShowPages()
        }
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
        .sheet(item: $partway) { card in
            PartwaySheet(model: ShowDetailModel(showID: card.id, user: user, library: library, services: data.showDetail))
        }
        .errorAlert(message: model.saveError, dismiss: model.dismissSaveError)
        .sensoryFeedback(.success, trigger: model.markedCount + startedCount)
        .background { Color.clear.errorAlert(message: library.shelfError, dismiss: library.dismissShelfError) }
        .undoToast(model.undo)
    }

    /// Reads each show's scores, title art, and next still once Home itself has settled, so the page a tile opens is complete.
    private func readShowPages() async {
        let still = ImagePipeline.pixelSize(forPoints: ShowDetailViewConstants.nextStillWidth, scale: displayScale)
        await model.readScoresAhead()
        for card in model.cards {
            guard !Task.isCancelled else { return }
            guard let url = TmdbImage.still(card.readyEpisode?.stillPath, size: .w300) else { continue }
            _ = await pipeline?.image(for: url, pixelSize: still)
        }
        for logo in await model.readTitleLogos() {
            guard !Task.isCancelled, let url = TitleArt.url(of: logo) else { return }
            _ = await pipeline?.image(for: url, pixelSize: TitleArt.pixelSize(at: displayScale))
        }
    }

    private var title: String {
        let greeting = model.greeting
        return typeSize.isAccessibilitySize ? greeting.title : greeting.title(name: user.nameForDisplay, fitting: titleWidth)
    }

    /// The room for the greeting inside the page's margins, beside the bell unless the title has a row to itself.
    private var titleWidth: CGFloat {
        let room = pageMargin.room(in: width)
        return sizeClass == .regular ? room : room - Metrics.minimumTapTarget - Metrics.spacingMedium
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            TodayLine()
            PhasedContent(phase: model.phase, failure: failure) { loaded(model.sections) } placeholder: { placeholder }
        }
    }

    private func loaded(_ sections: HomeSections) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            if let message = model.loadError {
                ErrorText(message: message, alignment: .leading)
                    .pageMargins()
            }
            if model.hasNoShows {
                firstShows
                    .transition(.blurReplace)
            } else if sections.cards.isEmpty {
                empty
            } else if model.isSettling {
                // Shows kept from last launch wait here until each one's place is known, instead of landing and then moving.
                placeholder
            } else {
                WatchingSections(sections: sections, zoom: zoom, actions: actions)
            }
            let watchlist = model.watchlist
            if !watchlist.isEmpty {
                HomeWatchlistSection(model: model, items: watchlist, zoom: zoom)
            }
            let lists = model.lists
            if !lists.isEmpty {
                HomeListsSection(lists: lists, owner: MemberRoute(id: user.id, username: user.username))
            }
        }
        .motionSensitiveAnimation(.snappy, value: sections.cards.map(\.id))
    }

    private var library: UserLibrary {
        data.members.library(for: user.id)
    }

    /// Popular shows to begin with, until there's one of the member's own.
    private var firstShows: some View {
        FirstShows(model: data.members.trending(for: user.id), library: library, zoom: zoom) { show in
            if await library.startWatching(show) { startedCount += 1 }
        } onFind: {
            routes.selectedTab = .search
        } onImport: {
            routes.importing = ImportRequest()
        }
        .padding(.top, Metrics.spacingLarge)
    }

    /// Leaves the line for how many shows are on, so the tiles land where their stand-ins were.
    private var placeholder: some View {
        HomePlaceholder()
            .padding(.top, Metrics.spacingLarge)
    }

    private var actions: UpNextActions {
        var actions = UpNextActions.home(model: model, data: data, openURL: openURL) { card in
            routes.homePath.append(.show(ShowRoute(card).zooming(from: HomeViewConstants.cardZoom(card.id))))
        } chooseDate: { card in
            datePrompt = card
        }
        actions.sayWhere = { partway = $0 }
        return actions
    }

    /// Nothing in progress yet, with the way to a first show; the button sits outside the system view, whose styling pales it.
    private var empty: some View {
        VStack(spacing: Metrics.spacingMedium) {
            ContentUnavailableView {
                Label("Nothing in Progress", systemImage: HomeViewConstants.Symbol.empty)
            } description: {
                Text("Mark an episode watched on any show and it'll show up here.")
                    .foregroundStyle(Palette.secondaryText)
            }
            AdaptiveGlassGroup {
                GlassActionButton(title: "Find a Show", systemImage: HomeViewConstants.Symbol.findShow, style: .prominent) {
                    routes.selectedTab = .search
                }
                .accessibilityIdentifier(AccessibilityID.Home.findShow)
            }
            .frame(maxWidth: HomeViewConstants.emptyActionWidth)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Metrics.spacingLarge)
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
