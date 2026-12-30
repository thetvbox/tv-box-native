import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Search before typing, like the TV app: picks, each service's charts, what members watch, trending shows, services, and genres.
struct SearchHome: View {
    let model: SearchModel
    let picks: PicksModel
    let members: TrendingModel
    let zoom: Namespace.ID
    let library: UserLibrary
    let onPick: (SearchFacet) -> Void
    let onRetry: () -> Void
    @State private var tuningPicks = false
    @Environment(\.isSearching) private var isSearching

    var body: some View {
        LazyVStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            if picks.isShown {
                PicksShelf(picks: picks, zoom: zoom, library: library) { tuningPicks = true }
            }
            ServiceChartsSection(model: model, zoom: zoom, library: library)
            if !members.popular.isEmpty { popular }
            trending
            if !model.topServices.isEmpty {
                ServicesRow(services: model.topServices) { onPick(.platform($0)) }
            }
            if !model.genres.isEmpty {
                GenreGrid(model: model) { onPick(.genre($0)) }
            }
        }
        // While the field is active its suggestions stand in for the page, as in the TV app.
        .opacity(isSearching ? 0 : 1)
        .accessibilityHidden(isSearching)
        .motionSensitiveAnimation(.easeOut, value: isSearching)
        // On the page rather than the shelf, which can leave while picks are gathered again and would take the sheet with it.
        .sheet(isPresented: $tuningPicks) { PicksTuneSheet(picks: picks) }
        .task { await members.load() }
    }

    /// The shows most members watched this week, once enough did, with totals and never names.
    private var popular: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            PosterShelf(
                title: Text("Popular on TV Box"),
                section: SearchViewConstants.popularSection,
                shows: members.popular.map { TmdbShowSummary($0.ref) },
                expected: members.popular.count,
                limit: members.popular.count,
                ranked: true,
                captions: totals,
                badges: members.badges,
                zoom: zoom,
                library: library
            )
            .accessibilityIdentifier(AccessibilityID.Search.popular)
            Text("What members watched this week. Nobody is named.")
                .textRole(.meta)
                .pageMargins()
        }
    }

    /// "12 members" under each show.
    private var totals: [Int: Text] {
        members.popular.reduce(into: [:]) { totals, show in totals[show.showID] = Text("^[\(show.memberCount) member](inflect: true)") }
    }

    @ViewBuilder private var trending: some View {
        if model.trendingPhase == .failed {
            SearchFailure(message: model.errorMessage, retry: onRetry)
        } else {
            PosterShelf(
                title: Text("Trending This Week"),
                section: SearchViewConstants.trendingSection,
                shows: model.trendingPhase == .loaded ? model.trending : [],
                expected: ShowsViewConstants.shelfLimit,
                badges: model.badges,
                zoom: zoom,
                library: library
            )
            .accessibilityIdentifier(AccessibilityID.Search.trending)
        }
    }
}

/// The region's top streaming services as a row of logos, each browsing that service's popular shows.
private struct ServicesRow: View {
    let services: [TmdbProviderListItem]
    let onPick: (String) -> Void
    @WideScaledMetric(relativeTo: .footnote) private var tileWidth = SearchViewConstants.serviceTileWidth
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("Browse by Service"))
                .pageMargins()
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(services, id: \.providerID) { service in
                        let name = ServiceName.short(service.providerName)
                        Button { onPick(name) } label: {
                            VStack(spacing: Metrics.spacingXSmall) {
                                ProviderLogo(
                                    path: service.logoPath,
                                    size: SearchViewConstants.serviceLogoSize,
                                    cornerRadius: SearchViewConstants.serviceLogoCorner
                                )
                                Text(name)
                                    .font(.caption.weight(.medium))
                                    .multilineTextAlignment(.center)
                                    .lineLimit(SearchViewConstants.serviceNameLines)
                            }
                            .frame(width: tileWidth)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.pressable)
                        .accessibilityLabel(Text(name))
                        .accessibilityHint(Text("Shows what's popular on \(name)."))
                    }
                }
                .padding(.leading, -overhang)
            }
            .scrollIndicators(.hidden)
            .pageScrollMargins()
        }
    }

    /// How far the first tile starts before the margin, so its logo and not the room around it lines up with the title.
    private var overhang: CGFloat {
        guard !typeSize.isAccessibilitySize else { return 0 }
        return (tileWidth - SearchViewConstants.serviceLogoSize) / Metrics.sides
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    @Previewable @Namespace var zoom
    let environment = PreviewSamples.environment()
    NavigationStack {
        ScrollView {
            SearchHome(
                model: model,
                picks: PreviewSamples.picks,
                members: environment.data.members.trending(for: PreviewSamples.user.id),
                zoom: zoom,
                library: environment.data.members.library(for: PreviewSamples.user.id),
                onPick: { _ in },
                onRetry: {}
            )
        }
    }
    .task {
        await model.loadTrending()
        await model.loadFacets()
        await model.loadCharts()
    }
}
