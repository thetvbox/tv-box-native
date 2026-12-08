import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Search before anything is typed, like the TV app's front page: a service's Top 10 and what's coming and going on it,
/// the week's trending shows, then services and genres to browse. Every section holds its place from the first frame,
/// so the page fills in where it stands instead of shuffling as each part arrives.
struct SearchHome: View {
    let model: SearchModel
    let zoom: Namespace.ID
    let library: UserLibrary
    let userID: UUID
    let onPick: (SearchFacet) -> Void
    let onRetry: () -> Void
    @Environment(\.isSearching) private var isSearching

    var body: some View {
        LazyVStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            ServiceChartsSection(model: model, zoom: zoom, library: library, userID: userID)
            trending
            if !model.topServices.isEmpty || !model.genres.isEmpty {
                BrowseSection(services: model.topServices, genres: model.genres, onPick: onPick)
            }
            if !model.charts.isEmpty {
                Text("Each service ranks its own Top 10. Charts from Movie of the Night.")
                    .textRole(.meta)
                    .foregroundStyle(Palette.secondaryText)
                    .padding(.horizontal, Metrics.spacingMedium)
            }
        }
        // While the field is active its suggestions stand in for the page, as in the TV app.
        .opacity(isSearching ? 0 : 1)
        .accessibilityHidden(isSearching)
        .motionSensitiveAnimation(.easeOut, value: isSearching)
    }

    @ViewBuilder private var trending: some View {
        if model.trendingPhase == .failed {
            LoadFailureView(title: "Couldn't Load Shows", message: model.errorMessage, retryID: AccessibilityID.Search.retry) {
                onRetry()
            }
        } else {
            SearchPosterShelf(
                title: Text("Trending This Week"),
                section: SearchViewConstants.trendingSection,
                shows: model.trendingPhase == .loaded ? model.trending : [],
                expected: SearchViewConstants.shelfLimit,
                model: model,
                zoom: zoom,
                library: library,
                userID: userID
            )
            .accessibilityIdentifier(AccessibilityID.Search.trending)
        }
    }
}

/// Ways to browse under one heading: the region's top services as a row of logos, then every genre as a chip.
private struct BrowseSection: View {
    let services: [TmdbProviderListItem]
    let genres: [TmdbGenre]
    let onPick: (SearchFacet) -> Void
    @WideScaledMetric(relativeTo: .footnote) private var tileWidth = SearchViewConstants.serviceTileWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("Browse"))
                .padding(.horizontal, Metrics.spacingMedium)
            if !services.isEmpty {
                servicesRow
            }
            if !genres.isEmpty {
                ChipRow {
                    ForEach(genres, id: \.id) { genre in
                        Button(genre.name) { onPick(.genre(genre)) }
                            .buttonStyle(.chip)
                            .accessibilityHint(Text("Shows popular \(genre.name) shows."))
                    }
                }
            }
        }
    }

    private var servicesRow: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Metrics.spacingSmall) {
                ForEach(services, id: \.providerID) { service in
                    let name = ServiceName.display(service.providerName)
                    Button { onPick(.platform(service.providerName)) } label: {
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
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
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
                zoom: zoom,
                library: environment.data.members.library(for: PreviewSamples.user.id),
                userID: PreviewSamples.user.id,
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
