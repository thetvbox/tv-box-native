import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome
import TVBoxSearch

/// Asks someone who just joined what they're watching, so their first Home has their own shows on it.
struct PickShowsView: View {
    let user: AppUser
    let data: DataServices
    let routes: AppRoutes
    let gate: AccountGate
    let artwork: ImagePipeline
    let onDone: () -> Void
    @State private var model: PickShowsModel
    @State private var query = ""
    @State private var attempt = 0
    @State private var isImporting = false
    @State private var hasCopiedLink = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize

    init(
        user: AppUser,
        data: DataServices,
        routes: AppRoutes,
        gate: AccountGate,
        artwork: ImagePipeline,
        onDone: @escaping () -> Void
    ) {
        self.user = user
        self.data = data
        self.routes = routes
        self.gate = gate
        self.artwork = artwork
        self.onDone = onDone
        let cameFor = gate.request.flatMap { $0.action == .start ? $0.show : nil }
        _model = State(initialValue: PickShowsModel(tmdb: data.members.tmdb, library: data.members.library(for: user.id), cameFor: cameFor))
    }

    private var trending: TrendingModel {
        data.members.trending(for: user.id)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
                    if model.searchedQuery.isEmpty { introduction }
                    shows
                    if typeSize.isAccessibilitySize { done }
                }
                .pageMargins()
                .padding(.bottom, Metrics.spacingLarge)
            }
            .navigationTitle("What Are You Watching?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip", action: skip)
                        .disabled(model.isSaving)
                        .accessibilityIdentifier(AccessibilityID.FirstPicks.skip)
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Search for a show"))
            // At the largest text sizes the button follows the shows instead of covering them.
            .adaptiveBottomBar { if !typeSize.isAccessibilitySize { done } }
        }
        .task { await trending.load() }
        .task(id: scenePhase) { hasCopiedLink = await FriendInvitation.isLinkCopied() }
        .task(id: PickSearch(query: query, attempt: attempt)) { await model.search(query) }
        .sensoryFeedback(.selection, trigger: model.picked)
        .sheet(isPresented: $isImporting, onDismiss: finishIfImported) {
            ImportHistoryView(model: data.members.importer(for: user.id, artwork: artwork))
        }
        .accessibilityIdentifier(AccessibilityID.FirstPicks.screen)
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            Text("Pick a few, and TV Box keeps your place in each one.")
                .foregroundStyle(Palette.secondaryText)
            Button("Import From Another App", systemImage: HomeViewConstants.Symbol.importHistory) { isImporting = true }
                .secondaryActionStyle()
                .accessibilityIdentifier(AccessibilityID.FirstPicks.importHistory)
            if hasCopiedLink || routes.personToOpen != nil { FriendInvitation(routes: routes) }
        }
    }

    @ViewBuilder private var shows: some View {
        let isSearching = !model.searchedQuery.isEmpty
        PhasedContent(phase: isSearching ? model.phase : trending.phase, failure: failure(isSearching: isSearching)) {
            let offered = model.shows(besides: trending.firstShows)
            if offered.isEmpty {
                ContentUnavailableView.search(text: model.searchedQuery)
            } else {
                grid(offered)
            }
        } placeholder: {
            SearchLoadingGrid()
        }
    }

    private func grid(_ offered: [TmdbShowSummary]) -> some View {
        PosterGrid(rowSpacing: Metrics.spacingMedium) {
            ForEach(Array(offered.enumerated()), id: \.element.id) { index, show in
                PickableShow(show: show, isPicked: model.isPicked(show.id)) { model.toggle(show) }
                    .shelfEntrance(at: index)
            }
        }
        .motionSensitiveAnimation(Motion.entrance, value: offered.map(\.id))
        .motionSensitiveAnimation(.snappy, value: model.picked)
    }

    private func failure(isSearching: Bool) -> LoadFailureView {
        LoadFailureView(
            title: "Couldn't Load Shows", message: isSearching ? model.searchError : trending.errorMessage,
            retryID: AccessibilityID.FirstPicks.retry
        ) {
            if isSearching { attempt += 1 } else { await trending.load() }
        }
    }

    private var done: some View {
        FormAction(title: title, error: model.saveError, isBusy: model.isSaving) {
            Task { await save() }
        }
        .disabled(model.picked.isEmpty)
    }

    private var title: LocalizedStringKey {
        model.picked.isEmpty ? "Pick a Show" : "Add ^[\(model.picked.count) Show](inflect: true)"
    }

    /// Whatever someone signed up to start is among these now, or was put back, so it isn't started again.
    private func save() async {
        guard await model.save() else { return }
        if let request = gate.request, request.action == .start { _ = gate.take(for: request.show.id) }
        onDone()
    }

    private func skip() {
        onDone()
    }

    /// An import that brought shows in answers the question.
    private func finishIfImported() {
        if !data.members.home(for: user.id).hasNoShows { onDone() }
    }
}

/// A search to run, again after a retry.
private struct PickSearch: Equatable {
    // periphery:ignore - only compared
    let query: String
    // periphery:ignore - only compared
    let attempt: Int
}

/// A poster that's picked with a tap, ringed and checked like every other choice made by sight.
private struct PickableShow: View {
    let show: TmdbShowSummary
    let isPicked: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ShowPosterCard(show: show, isChosen: isPicked)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityID.FirstPicks.show(show.id))
    }
}

#Preview {
    let environment = PreviewSamples.environment(.ready)
    PickShowsView(
        user: PreviewSamples.user, data: environment.data, routes: environment.routes, gate: environment.gate, artwork: environment.images
    ) {}
}
