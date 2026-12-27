import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// One show: its picture, what to watch next, what it's about, and its episodes, which sit beside the rest on a wide screen.
struct ShowDetailView: View {
    let route: ShowRoute
    @State private var model: ShowDetailModel
    @State private var prompt: DatePrompt?
    @State private var showingProviders = false
    @State private var showingLists = false
    @State private var titleShown = false
    @State private var overviewExpanded = false
    @State private var opened: OpenedEpisode?
    @State private var isWide = false
    @Namespace private var stills

    init(route: ShowRoute, user: AppUser, library: UserLibrary, services: ShowDetailServices) {
        self.route = route
        _model = State(initialValue: ShowDetailModel(
            showID: route.id, user: user, library: library, services: services, provider: route.provider
        ))
    }

    var body: some View {
        HStack(spacing: 0) {
            mainList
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
        .task { await model.loadOnce() }
        .task { await model.loadWatchLinks() }
        .task(id: model.progress?.currentSeasonNumber) { await model.readSeasonInProgress() }
        .sheet(item: $prompt) { prompt in
            WatchDateSheet(title: title(for: prompt)) { date in
                Task { await record(prompt, on: date) }
            }
        }
        .sheet(isPresented: $showingProviders) { ProviderPickerSheet(model: model) }
        .sheet(isPresented: $showingLists) { ListPickerSheet(model: model) }
        .sheet(item: $opened) { opened in
            EpisodeSheet(model: model, episode: opened.episode)
                .navigationTransition(.zoom(sourceID: opened.source, in: stills))
        }
        .errorAlert(message: model.errorMessage, dismiss: model.dismissError)
        .sensoryFeedback(.success, trigger: model.savedMarks)
        .sensoryFeedback(.impact(weight: .light), trigger: model.savedToggles)
    }

    /// The hero and everything about the show, with the episodes under it unless they have their own column.
    private var mainList: some View {
        List {
            ShowHeroView(route: route, show: model.show, logo: model.logo)
                .listRowInsets(EdgeInsets())
                .detailRow()
            switch model.phase {
            case .loaded:
                loadedRows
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

    @ViewBuilder private var loadedRows: some View {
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
        // The chips' own tap areas already space them from what's above and below.
        ScoreStrip(model: model)
            .pageMargins()
            .listRowInsets(EdgeInsets())
            .detailRow()
        ShowNextCard(model: model, stills: stills) { episode in
            opened = OpenedEpisode(episode: episode, source: ShowDetailViewConstants.nextStillSource)
        } onChooseDate: { episode in
            prompt = .episode(episode)
        } onRewatch: {
            prompt = .rewatch
        } onChangeService: {
            changeService()
        }
        .detailRow()
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            overview
            GenreChips(model: model)
        }
        .detailRow()
        // While the card above asks for the show's stars, they're there instead.
        if model.ratingAsk != .show {
            MyRatingRow(model: model)
                .detailRow()
        }
        if !model.rewatches.isEmpty {
            SectionTitle("Rewatches")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .detailRow()
            ForEach(model.rewatches) { rewatch in
                RewatchRow(rewatch: rewatch)
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.rewatch)
                    .swipeActions { deleteButton(rewatch) }
                    .contextMenu { deleteButton(rewatch) }
            }
        }
    }

    /// The seasons over the selected one's episodes.
    @ViewBuilder private var episodeRows: some View {
        if !model.realSeasons.isEmpty {
            EpisodesHeader(model: model) { prompt = .season }
                .padding(.top, isWide ? Metrics.spacingXSmall : Metrics.spacingMedium)
                .listRowInsets(EdgeInsets())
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
                opened = OpenedEpisode(episode: episode, source: episode.key)
            }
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

    /// Both buttons are there from the first frame, so none pops in after the page lands.
    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if let url = model.shareURL {
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: url, subject: Text(verbatim: route.name), preview: SharePreview(route.name)) {
                    Label("Share", systemImage: AppSymbols.share)
                }
                .tint(Color.primary)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.share)
            }
        }
        AdaptiveOverflowMenu {
            ShowMenuItems(model: model) {
                showingLists = model.mayOpenWithAccount()
            } onChangeService: {
                changeService()
            } onChooseFinishDate: {
                prompt = .allEpisodes
            } onRewatch: {
                prompt = .rewatch
            }
        }
    }

    private func changeService() {
        showingProviders = model.mayOpenWithAccount()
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

/// An episode opened over the page, and the still its sheet zooms out of.
private struct OpenedEpisode: Identifiable {
    let episode: TmdbEpisode
    let source: AnyHashable

    var id: AnyHashable { source }

    init(episode: TmdbEpisode, source: some Hashable) {
        self.episode = episode
        self.source = AnyHashable(source)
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
