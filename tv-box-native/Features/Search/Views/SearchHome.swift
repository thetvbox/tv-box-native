import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Search before typing, like the TV app: a service's Top 10, what's coming and going, trending shows, services, and genres.
struct SearchHome: View {
    let model: SearchModel
    let picks: PicksModel
    let zoom: Namespace.ID
    let library: UserLibrary
    let userID: UUID
    /// Asks Apple Intelligence for a plain-words search; nil where it isn't available.
    var onAsk: ((String) -> Void)?
    let onPick: (SearchFacet) -> Void
    let onRetry: () -> Void
    @Environment(\.isSearching) private var isSearching

    var body: some View {
        LazyVStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            if !picks.picks.isEmpty {
                SearchPosterShelf(
                    title: Text("Picks for You"),
                    section: SearchViewConstants.picksSection,
                    shows: picks.picks.map(\.show),
                    expected: SearchViewConstants.shelfLimit,
                    captions: Dictionary(uniqueKeysWithValues: picks.picks.map { ($0.id, Self.caption(for: $0)) }),
                    notInterested: { show in
                        guard let pick = picks.picks.first(where: { $0.id == show.id }) else { return }
                        Task { await picks.notInterested(pick) }
                    },
                    model: model,
                    zoom: zoom,
                    library: library,
                    userID: userID
                )
                .accessibilityIdentifier(AccessibilityID.Search.picks)
            }
            if let onAsk {
                AskExamples(ask: onAsk)
            }
            ServiceChartsSection(model: model, zoom: zoom, library: library, userID: userID)
            trending
            if !model.topServices.isEmpty {
                ServicesRow(services: model.topServices) { onPick(.platform($0)) }
            }
            if !model.genres.isEmpty {
                GenreGrid(genres: model.genres) { onPick(.genre($0)) }
            }
        }
        .errorAlert(message: picks.errorMessage, dismiss: picks.dismissError)
        // While the field is active its suggestions stand in for the page, as in the TV app.
        .opacity(isSearching ? 0 : 1)
        .accessibilityHidden(isSearching)
        .motionSensitiveAnimation(.easeOut, value: isSearching)
    }

    /// Apple Intelligence's line on why, or else the favorite it came from.
    private static func caption(for pick: Pick) -> Text {
        pick.reason.map { Text(verbatim: $0) } ?? Text("Because you loved \(pick.because.name)")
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

/// The region's top streaming services as a row of logos, each browsing that service's popular shows.
private struct ServicesRow: View {
    let services: [TmdbProviderListItem]
    let onPick: (String) -> Void
    @WideScaledMetric(relativeTo: .footnote) private var tileWidth = SearchViewConstants.serviceTileWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("Browse by Service"))
                .padding(.horizontal, Metrics.spacingMedium)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(services, id: \.providerID) { service in
                        let name = ServiceName.display(service.providerName)
                        Button { onPick(service.providerName) } label: {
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
}

/// Every genre as a tile in two columns, each browsing its popular shows.
private struct GenreGrid: View {
    let genres: [TmdbGenre]
    let onPick: (TmdbGenre) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("Browse by Genre"))
            let columns = Array(
                repeating: GridItem(.flexible(), spacing: Metrics.spacingSmall),
                count: typeSize.isAccessibilitySize ? 1 : SearchViewConstants.genreColumns
            )
            LazyVGrid(columns: columns, spacing: Metrics.spacingSmall) {
                ForEach(genres, id: \.id) { genre in
                    Button { onPick(genre) } label: {
                        HStack(spacing: Metrics.spacingXSmall) {
                            Text(genre.name)
                                .textRole(.rowTitle)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Image(systemName: SearchViewConstants.Symbol.chevron)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Palette.secondaryText)
                        }
                        .padding(.horizontal, Metrics.spacingSmall)
                        .frame(maxWidth: .infinity, minHeight: SearchViewConstants.genreTileHeight)
                        .background(Palette.quietFill, in: .rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
                        .contentShape(.rect)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityHint(Text("Shows popular \(genre.name) shows."))
                }
            }
        }
        .padding(.horizontal, Metrics.spacingMedium)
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
                picks: PicksModel(
                    services: environment.data.search,
                    library: environment.data.members.library(for: PreviewSamples.user.id),
                    writer: nil
                ),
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
