import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// One show: hero, actions, streaming, progress, ratings, rewatches, and episodes, which sit beside the rest on a wide screen.
struct ShowDetailView: View {
    let route: ShowRoute
    @State private var model: ShowDetailModel
    @State private var prompt: DatePrompt?
    @State private var showingProviders = false
    @State private var showingLists = false
    @State private var titleShown = false
    @State private var overviewExpanded = false
    @State private var jumpedTo: EpisodeKey?
    /// Whether the page has already opened on the next episode, so coming back to it doesn't scroll again.
    @State private var focused = false
    @State private var openedEpisode: TmdbEpisode?
    @State private var isWide = false
    @Namespace private var stills

    init(route: ShowRoute, user: AppUser, library: UserLibrary, services: ShowDetailServices) {
        self.route = route
        _model = State(initialValue: ShowDetailModel(showID: route.id, user: user, library: library, services: services))
    }

    var body: some View {
        ScrollViewReader { proxy in
            page(scrollingWith: proxy)
                .task(id: model.phase == .loaded && model.nextUp != nil) { await focusNextUp(proxy) }
        }
    }

    private func page(scrollingWith proxy: ScrollViewProxy) -> some View {
        HStack(spacing: 0) {
            mainList(proxy)
            if isWide {
                List {
                    if model.phase == .loaded { episodeRows }
                }
                .listStyle(.plain)
                .keepsMarginBesideColumn()
                .accessibilityIdentifier(AccessibilityID.ShowDetail.episodesPane)
            }
        }
        .fitsTwoColumns($isWide)
        .userActivity(ShowHandoff.activityType, element: route) { route, activity in ShowHandoff.describe(route, in: activity) }
        .fittingNavigationTitle(Text(verbatim: titleShown ? model.show?.name ?? route.name : ""))
        .toolbar { toolbar }
        .task {
            guard model.phase == .idle else { return }
            await model.load()
        }
        .task { await model.loadWatchLinks() }
        .sheet(item: $prompt) { prompt in
            WatchDateSheet(title: title(for: prompt)) { date in
                Task { await record(prompt, on: date) }
            }
        }
        .sheet(isPresented: $showingProviders) { ProviderPickerSheet(model: model) }

        .sheet(isPresented: $showingLists) { ListPickerSheet(model: model) }
        .sheet(item: $openedEpisode) { episode in
            EpisodeSheet(model: model, episode: episode)
                .navigationTransition(.zoom(sourceID: episode.key, in: stills))
        }
        .errorAlert(message: model.errorMessage, dismiss: model.dismissError)
        .sensoryFeedback(.success, trigger: model.savedMarks)
        .sensoryFeedback(.selection, trigger: jumpedTo)
    }

    /// The hero and everything about the show, with the episodes under it unless they have their own column.
    private func mainList(_ proxy: ScrollViewProxy) -> some View {
        List {
            ShowHeroView(route: route, show: model.show)
                .listRowInsets(EdgeInsets())
                .detailRow()
            switch model.phase {
            case .loaded:
                loadedRows(proxy)
                if !isWide { episodeRows }
            case .failed:
                ShowLoadFailure(model: model).detailRow()
            default:
                LoadingIndicator()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Metrics.spacingLarge)
                    .detailRow()
            }
        }
        .listStyle(.plain)
        .ignoresSafeArea(edges: .top)
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y > ShowDetailViewConstants.titleRevealOffset
        } action: { _, shown in
            titleShown = shown
        }
        .accessibilityIdentifier(AccessibilityID.ShowDetail.screen)
    }

    @ViewBuilder private func loadedRows(_ proxy: ScrollViewProxy) -> some View {
        if let message = model.partError {
            VStack(spacing: Metrics.spacingSmall) {
                ErrorText(message: message)
                Button("Try Again") { Task { await model.retryParts() } }
                    .secondaryActionStyle()
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.retryParts)
            }
            .frame(maxWidth: .infinity)
            .detailRow()
        }
        VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
            ShowActionsView(model: model) { showingLists = true }
            overview
        }
        .padding(.top, Metrics.spacingXSmall)
        .detailRow()
        GenreChips(genres: model.show?.genres ?? [])
            .listRowInsets(EdgeInsets())
            .detailRow()
        sectionHeader("Where to Watch")
        StreamingRow(model: model) { showingProviders = true }
            .detailRow()
        sectionHeader("Progress")
        ShowProgressView(model: model) {
            prompt = .allEpisodes
        } onChooseEpisodeDate: { episode in
            prompt = .episode(episode)
        } onJumpToNextUp: {
            jumpToNextUp(proxy)
        } onSelectSeason: { number in
            showSeason(number, proxy)
        }
        .detailRow()
        if model.tracking.isFinished || !model.rewatches.isEmpty {
            RewatchesHeader(model: model) { prompt = .rewatch }
                .detailRow()
            ForEach(model.rewatches) { rewatch in
                RewatchRow(rewatch: rewatch)
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.rewatch)
                    .swipeActions { deleteButton(rewatch) }
                    .contextMenu { deleteButton(rewatch) }
            }
        }
        sectionHeader("Ratings")
        ShowScoresView(model: model)
            .detailRow()
    }

    /// The season picker over the selected season's episodes.
    @ViewBuilder private var episodeRows: some View {
        if !model.realSeasons.isEmpty {
            SeasonHeader(model: model) { prompt = .season }
                .padding(.top, isWide ? Metrics.spacingXSmall : Metrics.spacingLarge)
                .detailRow()
                .id(ShowDetailViewConstants.episodesAnchor)
            episodes
        }
    }

    /// A section's bold title with room above it, so the page reads as titled parts like the TV app's.
    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        SectionHeader(Text(title))
            .padding(.top, Metrics.spacingLarge)
            .detailRow()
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

    /// The selected season's episodes, always one `ForEach` so the list never swaps a placeholder row for a run of rows.
    @ViewBuilder private var episodes: some View {
        let watches = model.watches
        let watched = Set(watches.keys)
        let next = model.nextUp?.key
        ForEach(model.selectedSeasonDetail?.episodes ?? []) { episode in
            EpisodeListRow(
                model: model,
                episode: episode,
                watch: watches[episode.key],
                isNextUp: episode.key == next,
                mightSpoil: model.mightSpoil(episode, after: next, watched: watched),
                stills: stills
            ) { episode in
                prompt = .episode(episode)
            } onOpen: { episode in
                openedEpisode = episode
            }
            .id(episode.key)
        }
        if model.selectedSeasonDetail == nil {
            if let error = model.seasonError {
                VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                    ErrorText(message: error)
                    Button("Try Again") {
                        guard let number = model.selectedSeason else { return }
                        Task { await model.selectSeason(number) }
                    }
                    .secondaryActionStyle()
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.retrySeason)
                }
                .detailRow()
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .detailRow()
            }
        }
    }

    private func deleteButton(_ rewatch: ShowRewatch) -> some View {
        Button("Delete", systemImage: ShowDetailViewConstants.Symbol.delete, role: .destructive) {
            Task { await model.deleteRewatch(rewatch.id) }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if model.canCatchUp {
            ToolbarItem(placement: .primaryAction) { CatchUpButton(model: model) }
        }
        if let url = model.shareURL {
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: url, subject: Text(verbatim: route.name), preview: SharePreview(route.name)) {
                    Label("Share", systemImage: ShowDetailViewConstants.Symbol.share)
                }
                .accessibilityIdentifier(AccessibilityID.ShowDetail.share)
            }
        }
        // Dropping is rare and final-sounding, so it waits in the system's overflow menu.
        if model.tracking.canDrop {
            AdaptiveOverflowMenu {
                let dropped = model.tracking.isDropped
                Button(
                    dropped ? "Pick Back Up" : "Drop Show",
                    systemImage: dropped ? ShowDetailViewConstants.Symbol.pickUp : ShowDetailViewConstants.Symbol.drop,
                    role: dropped ? nil : .destructive
                ) {
                    Task { await model.toggleDropped() }
                }
            }
        }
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

extension ShowDetailView {
    /// Opens on the next episode when the page came from Continue Watching, once, after the zoom in has settled.
    private func focusNextUp(_ proxy: ScrollViewProxy) async {
        guard route.focusesNextUp, !focused, model.phase == .loaded, model.nextUp != nil else { return }
        focused = true
        guard let key = await model.goToNextUp() else { return }
        try? await Task.sleep(for: ShowDetailViewConstants.focusDelay)
        jumpedTo = key
        withAnimation(.snappy) { proxy.scrollTo(key, anchor: .center) }
    }

    /// Opens a season from its progress card and brings its episodes up to the top of the screen.
    private func showSeason(_ number: Int, _ proxy: ScrollViewProxy) {
        Task {
            if model.selectedSeason != number { await model.selectSeason(number) }
            withAnimation(.snappy) { proxy.scrollTo(ShowDetailViewConstants.episodesAnchor, anchor: .top) }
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
