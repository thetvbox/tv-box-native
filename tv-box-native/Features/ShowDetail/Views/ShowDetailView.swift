import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// One show: a stretchy hero, quick actions, ratings, progress, rewatches, where it streams, and every episode by season.
struct ShowDetailView: View {
    let route: ShowRoute
    @State private var model: ShowDetailModel
    @State private var prompt: DatePrompt?
    @State private var showingProviders = false
    @State private var showingLists = false
    @State private var titleShown = false
    @State private var overviewExpanded = false
    @State private var jumpedTo: EpisodeKey?

    init(route: ShowRoute, user: AppUser, library: UserLibrary, services: ShowDetailServices) {
        self.route = route
        _model = State(initialValue: ShowDetailModel(showID: route.id, user: user, library: library, services: services))
    }

    var body: some View {
        ScrollViewReader { proxy in
            page(scrollingWith: proxy)
        }
    }

    private func page(scrollingWith proxy: ScrollViewProxy) -> some View {
        List {
            ShowHeroView(route: route, show: model.show)
                .listRowInsets(EdgeInsets())
                .detailRow()
            switch model.phase {
            case .loaded:
                loadedRows(proxy)
            case .failed:
                failure.detailRow()
            default:
                LoadingIndicator()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Metrics.spacingLarge)
                    .detailRow()
            }
        }
        .listStyle(.plain)
        .ignoresSafeArea(edges: .top)
        .navigationTitle(titleShown ? model.show?.name ?? route.name : "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y > ShowDetailViewConstants.titleRevealOffset
        } action: { _, shown in
            titleShown = shown
        }
        .accessibilityIdentifier(AccessibilityID.ShowDetail.screen)
        .userActivity(ShowHandoff.activityType, element: route) { route, activity in ShowHandoff.describe(route, in: activity) }
        .task {
            guard model.phase == .idle else { return }
            await model.load()
        }
        .sheet(item: $prompt) { prompt in
            WatchDateSheet(title: title(for: prompt)) { date in
                Task { await record(prompt, on: date) }
            }
        }
        .sheet(isPresented: $showingProviders) { ProviderPickerSheet(model: model) }
        .sheet(isPresented: $showingLists) { ListPickerSheet(model: model) }
        .errorAlert(message: model.errorMessage, dismiss: model.dismissError)
        .sensoryFeedback(.success, trigger: model.watchedKeys.count) { old, new in new > old }
        .sensoryFeedback(.selection, trigger: jumpedTo)
    }

    @ViewBuilder private func loadedRows(_ proxy: ScrollViewProxy) -> some View {
        if let message = model.partError {
            VStack(spacing: Metrics.spacingSmall) {
                ErrorText(message: message)
                Button("Try Again") { Task { await model.retryParts() } }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.retryParts)
            }
            .frame(maxWidth: .infinity)
            .detailRow()
        }
        VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
            ShowActionsView(model: model) { showingLists = true }
            overview
            ShowScoresView(model: model)
        }
        .padding(.top, Metrics.spacingXSmall)
        .detailRow()
        ShowProgressView(model: model) {
            prompt = .allEpisodes
        } onJumpToNextUp: {
            jumpToNextUp(proxy)
        }
        .detailRow()
        if model.tracking.isFinished || !model.rewatches.isEmpty {
            RewatchesHeader(model: model) { prompt = .rewatch }
                .detailRow()
            ForEach(model.rewatches) { rewatch in
                RewatchRow(rewatch: rewatch)
                    .swipeActions { deleteButton(rewatch) }
                    .contextMenu { deleteButton(rewatch) }
            }
        }
        StreamingRow(model: model) { showingProviders = true }
            .detailRow()
        if !model.realSeasons.isEmpty {
            SeasonHeader(model: model) { prompt = .season }
                .detailRow()
            episodes
        }
    }

    @ViewBuilder private var overview: some View {
        if let overview = model.show?.overview, !overview.isEmpty {
            let expandable = overview.count > ShowDetailViewConstants.overviewExpandableLength
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(overview)
                    .lineLimit(overviewExpanded || !expandable ? nil : ShowDetailViewConstants.overviewLineLimit)
                if expandable {
                    Button(overviewExpanded ? "Less" : "More") { overviewExpanded.toggle() }
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.borderless)
                }
            }
            .motionSensitiveAnimation(.snappy, value: overviewExpanded)
        }
    }

    @ViewBuilder private var episodes: some View {
        if let season = model.selectedSeasonDetail {
            let watched = model.watchedKeys
            ForEach(season.episodes) { episode in
                episodeRow(episode, isWatched: watched.contains(episode.key))
                    .id(episode.key)
            }
        } else if let error = model.seasonError {
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                ErrorText(message: error)
                Button("Try Again") {
                    guard let number = model.selectedSeason else { return }
                    Task { await model.selectSeason(number) }
                }
                .buttonStyle(.glass)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.retrySeason)
            }
            .detailRow()
        } else {
            ProgressView()
                .frame(maxWidth: .infinity)
                .detailRow()
        }
    }

    private func episodeRow(_ episode: TmdbEpisode, isWatched: Bool) -> some View {
        let hasAired = model.hasAired(episode)
        return EpisodeRow(episode: episode, isWatched: isWatched, hasAired: hasAired, airDate: model.airDate(of: episode)) {
            Task { await model.toggleWatched(episode) }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if hasAired {
                Button(
                    isWatched ? "Unwatch" : "Watched",
                    systemImage: isWatched ? ShowDetailViewConstants.Symbol.unmark : ShowDetailViewConstants.Symbol.watched
                ) {
                    Task { await model.toggleWatched(episode) }
                }
                .tint(isWatched ? Palette.secondaryText : Palette.accent)
            }
        }
        .swipeActions(edge: .trailing) {
            if hasAired {
                Button("Up to Here", systemImage: ShowDetailViewConstants.Symbol.upToHere) {
                    Task { await model.markWatchedUpTo(episode) }
                }
                .tint(.indigo)
            }
        }
        .contextMenu {
            if hasAired { episodeMenu(episode, isWatched: isWatched) }
        }
    }

    @ViewBuilder
    private func episodeMenu(_ episode: TmdbEpisode, isWatched: Bool) -> some View {
        if isWatched {
            Button("Mark Unwatched", systemImage: ShowDetailViewConstants.Symbol.unmark) {
                Task { await model.toggleWatched(episode) }
            }
        } else {
            Button("Mark Watched", systemImage: ShowDetailViewConstants.Symbol.watched) {
                Task { await model.markWatched(episode, on: .now) }
            }
        }
        Button("Watched On…", systemImage: ShowDetailViewConstants.Symbol.calendar) { prompt = .episode(episode) }
        Button("Watched, Date Unknown", systemImage: ShowDetailViewConstants.Symbol.unknownDate) {
            Task { await model.markWatched(episode, on: .unknown) }
        }
        Button("Mark Watched Up to Here", systemImage: ShowDetailViewConstants.Symbol.upToHere) {
            Task { await model.markWatchedUpTo(episode) }
        }
    }

    /// Opens the season in progress and scrolls its next episode into the middle of the screen.
    private func jumpToNextUp(_ proxy: ScrollViewProxy) {
        Task {
            guard let key = await model.goToNextUp() else { return }
            jumpedTo = key
            withAnimation(.snappy) { proxy.scrollTo(key, anchor: .center) }
        }
    }

    private func deleteButton(_ rewatch: ShowRewatch) -> some View {
        Button("Delete", systemImage: ShowDetailViewConstants.Symbol.delete, role: .destructive) {
            Task { await model.deleteRewatch(rewatch.id) }
        }
    }

    private var failure: some View {
        LoadFailureView(title: "Couldn't Load This Show", message: model.loadError, retryID: AccessibilityID.ShowDetail.retry) {
            await model.load()
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if let url = model.shareURL {
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: url, subject: Text(verbatim: route.name), preview: SharePreview(route.name)) {
                    Label("Share", systemImage: ShowDetailViewConstants.Symbol.share)
                }
                .accessibilityIdentifier(AccessibilityID.ShowDetail.share)
            }
        }
        if model.tracking.canDrop {
            ToolbarItem(placement: .primaryAction) { moreMenu }
        }
    }

    /// Dropping is rare and final-sounding, so it lives in the ellipsis menu like Music's album actions.
    private var moreMenu: some View {
        let dropped = model.tracking.isDropped
        return Menu {
            Button(
                dropped ? "Pick Back Up" : "Drop Show",
                systemImage: dropped ? ShowDetailViewConstants.Symbol.pickUp : ShowDetailViewConstants.Symbol.drop,
                role: dropped ? nil : .destructive
            ) {
                Task { await model.toggleDropped() }
            }
        } label: {
            Label("More", systemImage: ShowDetailViewConstants.Symbol.more)
        }
        .accessibilityIdentifier(AccessibilityID.ShowDetail.more)
    }

    private func title(for prompt: DatePrompt) -> LocalizedStringKey {
        switch prompt {
        case .episode: "Watched On"
        case .season: "Season Watched On"
        case .allEpisodes: "Finished On"
        case .rewatch: "Rewatched On"
        }
    }

    private func record(_ prompt: DatePrompt, on date: Date) async {
        switch prompt {
        case .episode(let episode): await model.markWatched(episode, on: .on(date))
        case .season: await model.markSeasonWatched(on: .on(date))
        case .allEpisodes: await model.markAllWatched(on: .on(date))
        case .rewatch: await model.logRewatch(on: date)
        }
    }
}

private extension View {
    /// A list row with no separator or background, so sections read as one page rather than table cells.
    func detailRow() -> some View {
        listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}

#Preview {
    let environment = PreviewSamples.environment(.ready)
    let user = PreviewSamples.user
    let severanceID = 95_396
    NavigationStack {
        ShowDetailView(
            route: ShowRoute(id: severanceID, name: "Severance", posterPath: nil),
            user: user,
            library: environment.data.members.library(for: user.id),
            services: environment.data.showDetail
        )
    }
}
