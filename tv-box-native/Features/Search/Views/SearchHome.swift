import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Search before anything is typed, like the TV app's front page: services, the week's top shows, each service's shelf, and genres.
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
            if !model.topServices.isEmpty {
                ServicesRow(services: model.topServices) { onPick(.platform($0)) }
            }
            trending
            ForEach(model.serviceShelves) { shelf in
                PosterShelf(
                    title: Text("Popular on \(shelf.name)"),
                    section: shelf.id,
                    shows: shelf.shows,
                    model: model,
                    zoom: zoom,
                    library: library,
                    userID: userID
                ) {
                    onPick(.platform(shelf.name))
                }
            }
            if !model.genres.isEmpty {
                GenreGrid(genres: model.genres) { onPick(.genre($0)) }
            }
        }
        // While the field is active its suggestions stand in for the page, as in the TV app.
        .opacity(isSearching ? 0 : 1)
        .accessibilityHidden(isSearching)
        .motionSensitiveAnimation(.easeOut, value: isSearching)
    }

    @ViewBuilder private var trending: some View {
        switch model.trendingPhase {
        case .failed:
            LoadFailureView(title: "Couldn't Load Shows", message: model.errorMessage, retryID: AccessibilityID.Search.retry) {
                onRetry()
            }
        case .loaded:
            PosterShelf(
                title: Text("Trending This Week"),
                section: SearchViewConstants.trendingSection,
                shows: model.trending,
                ranked: true,
                model: model,
                zoom: zoom,
                library: library,
                userID: userID
            )
            .accessibilityIdentifier(AccessibilityID.Search.trending)
        default:
            LoadingIndicator()
                .frame(maxWidth: .infinity)
                .padding(.vertical, Metrics.spacingScreenTop)
        }
    }
}

/// The region's top streaming services as a row of logos, each browsing that service's popular shows.
private struct ServicesRow: View {
    let services: [TmdbProviderListItem]
    let onPick: (String) -> Void
    @ScaledMetric(relativeTo: .footnote) private var tileWidth = SearchViewConstants.serviceTileWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("Browse by Service"))
                .padding(.horizontal, Metrics.spacingMedium)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(services, id: \.providerID) { service in
                        Button { onPick(service.providerName) } label: {
                            VStack(spacing: Metrics.spacingXSmall) {
                                ProviderLogo(
                                    path: service.logoPath,
                                    size: SearchViewConstants.serviceLogoSize,
                                    cornerRadius: SearchViewConstants.serviceLogoCorner
                                )
                                Text(service.providerName)
                                    .font(.caption.weight(.medium))
                                    .multilineTextAlignment(.center)
                                    .lineLimit(SearchViewConstants.serviceNameLines)
                            }
                            .frame(width: tileWidth)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(service.providerName))
                        .accessibilityHint(Text("Shows what's popular on \(service.providerName)."))
                    }
                }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
        }
    }
}

/// A titled row of posters, numbered when ranked, with See All when it leads somewhere fuller.
private struct PosterShelf: View {
    let title: Text
    let section: String
    let shows: [TmdbShowSummary]
    var ranked = false
    let model: SearchModel
    let zoom: Namespace.ID
    let library: UserLibrary
    let userID: UUID
    var onSeeAll: (() -> Void)?
    @ScaledMetric(relativeTo: .footnote) private var posterWidth = SearchViewConstants.shelfPosterWidth

    init(
        title: Text,
        section: String,
        shows: [TmdbShowSummary],
        ranked: Bool = false,
        model: SearchModel,
        zoom: Namespace.ID,
        library: UserLibrary,
        userID: UUID,
        onSeeAll: (() -> Void)? = nil
    ) {
        self.title = title
        self.section = section
        self.shows = shows
        self.ranked = ranked
        self.model = model
        self.zoom = zoom
        self.library = library
        self.userID = userID
        self.onSeeAll = onSeeAll
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(title) {
                if let onSeeAll {
                    Button("See All", action: onSeeAll)
                        .frame(minHeight: Metrics.minimumTapTarget)
                }
            }
            .padding(.horizontal, Metrics.spacingMedium)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(Array(shows.prefix(SearchViewConstants.shelfLimit).enumerated()), id: \.element.id) { index, show in
                        let source = SearchViewConstants.zoom(section, show.id)
                        NavigationLink(value: ShowRoute(show).zooming(from: source)) {
                            HStack(alignment: .bottom, spacing: 0) {
                                if ranked { rank(index + 1) }
                                ShowPosterCard(show: show, provider: model.badges[show.id])
                                    .frame(width: posterWidth)
                                    .matchedTransitionSource(id: source, in: zoom)
                            }
                        }
                        .buttonStyle(.plain)
                        .contextMenu { SearchPosterMenu(show: show, library: library, userID: userID) }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
        }
        .accessibilityElement(children: .contain)
    }

    /// The show's place this week in big outlined numerals beside its poster, like the TV app's Top Shows.
    private func rank(_ place: Int) -> some View {
        Text(place, format: .number)
            .font(.system(size: SearchViewConstants.rankSize, weight: .heavy, design: .rounded))
            .foregroundStyle(Palette.secondaryText)
            .padding(.trailing, Metrics.spacingTiny)
            .padding(.bottom, SearchViewConstants.rankBottomInset)
            .accessibilityLabel(Text("Number \(place)"))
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
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Shows popular \(genre.name) shows."))
                }
            }
        }
        .padding(.horizontal, Metrics.spacingMedium)
    }
}

#Preview {
    @Previewable @State var model = SearchModel(
        services: PreviewSamples.search,
        recents: RecentSearches(userID: PreviewSamples.user.id)
    )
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
        await model.loadServiceShelves()
    }
}
