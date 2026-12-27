import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// What everyone is watching, as shows and totals and never people: TV Box's own list once there is one, then TMDB's for the week.
struct TrendingView: View {
    let model: TrendingModel
    let requests: [Member]
    let library: UserLibrary
    let zoom: Namespace.ID

    var body: some View {
        content
            .task { await model.load() }
    }

    private var content: some View {
        let failure = LoadFailureView(
            title: "Couldn't Load Trending", message: model.errorMessage, retryID: AccessibilityID.Activity.retry
        ) {
            await model.load()
        }
        return PhasedContent(phase: model.phase, failure: failure) {
            page { shows }
        } placeholder: {
            page { SearchLoadingGrid().pageMargins() }
        }
    }

    private func page(@ViewBuilder _ shows: () -> some View) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
                FollowRequestsLink(requests: requests, isCard: true)
                    .pageMargins()
                shows()
            }
            .padding(.vertical, Metrics.spacingMedium)
        }
        .background(Palette.groupedBackground)
        .pullToRefresh { await model.refresh() }
        .accessibilityIdentifier(AccessibilityID.Activity.trending)
    }

    @ViewBuilder private var shows: some View {
        if !model.popular.isEmpty { popular }
        if !model.everywhere.isEmpty { everywhere }
    }

    private var popular: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            PosterShelf(
                title: Text("Popular on TV Box"),
                section: ActivityViewConstants.popularSection,
                shows: model.popular.map { TmdbShowSummary($0.ref) },
                expected: model.popular.count,
                limit: model.popular.count,
                ranked: true,
                captions: totals,
                badges: model.badges,
                zoom: zoom,
                library: library
            )
            .accessibilityIdentifier(AccessibilityID.Activity.popular)
            Text("What members watched this week. Nobody is named.")
                .textRole(.meta)
                .pageMargins()
        }
    }

    /// "12 members" under each of TV Box's own shows.
    private var totals: [Int: Text] {
        model.popular.reduce(into: [:]) { totals, show in totals[show.showID] = Text("^[\(show.memberCount) member](inflect: true)") }
    }

    private var everywhere: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("Trending Everywhere"))
            PosterGrid(rowSpacing: Metrics.spacingMedium) {
                ForEach(Array(model.everywhere.enumerated()), id: \.element.id) { index, show in
                    let source = ActivityViewConstants.zoomPrefix + String(show.id)
                    NavigationLink(value: PeopleRoute.show(ShowRoute(show).zooming(from: source))) {
                        ShowPosterCard(show: show, provider: model.badges[show.id])
                            .matchedTransitionSource(id: source, in: zoom)
                    }
                    .buttonStyle(.pressable)
                    .contextMenu { ShowPosterMenu(show: show, library: library) }
                    .shelfEntrance(at: index)
                }
            }
            .motionSensitiveAnimation(Motion.entrance, value: model.everywhere.map(\.id))
        }
        .pageMargins()
    }
}

#Preview {
    @Previewable @Namespace var zoom
    NavigationStack {
        TrendingView(
            model: PreviewSamples.members.trending(for: PreviewSamples.user.id), requests: [], library: PreviewSamples.library, zoom: zoom
        )
    }
}
