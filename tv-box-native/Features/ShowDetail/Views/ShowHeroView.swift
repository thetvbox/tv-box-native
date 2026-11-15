import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A stretchy full-bleed backdrop fading into the page, with the poster rising out of it beside the name and facts.
struct ShowHeroView: View {
    let route: ShowRoute
    let show: TmdbShowDetail?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            backdrop
                .frame(height: ShowDetailViewConstants.heroHeight)
                .frame(maxWidth: .infinity)
            identity
        }
        .userActivity(ShowHandoff.activityType, element: route) { route, activity in ShowHandoff.describe(route, in: activity) }
    }

    private var backdrop: some View {
        let height = ShowDetailViewConstants.heroHeight
        return Palette.secondaryFill
            .overlay {
                RemoteImage(url: backdropURL)
            }
            .clipped()
            .overlay { fade }
            .visualEffect { content, proxy in
                let pull = max(0, proxy.frame(in: .scrollView(axis: .vertical)).minY)
                return content.scaleEffect(1 + pull / height, anchor: .bottom)
            }
            .accessibilityHidden(true)
    }

    private var backdropURL: URL? {
        if let backdrop = show?.backdropPath { return TmdbImage.backdrop(backdrop) }
        return TmdbImage.poster(show?.posterPath ?? route.posterPath, size: .w780)
    }

    private var fade: some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: ShowDetailViewConstants.heroFadeStart),
                .init(color: Color(uiColor: .systemBackground), location: ShowDetailViewConstants.heroFadeEnd)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// The poster overlapping the backdrop beside the name and facts; at accessibility sizes the text takes the full width.
    private var identity: some View {
        HStack(alignment: .top, spacing: Metrics.spacingMedium) {
            if !typeSize.isAccessibilitySize {
                PosterImage(path: show?.posterPath ?? route.posterPath)
                    .frame(width: ShowDetailViewConstants.heroPosterWidth)
                    .shadow(radius: Metrics.spacingXSmall)
                    .padding(.top, -ShowDetailViewConstants.heroPosterOverlap)
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(show?.name ?? route.name)
                    .font(.title.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let facts {
                    Text(verbatim: facts)
                        .font(.subheadline.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Metrics.spacingMedium)
        .padding(.vertical, Metrics.spacingSmall)
    }

    /// The first year, the leading genres, and the number of seasons, joined by middle dots.
    private var facts: String? {
        guard let show else { return nil }
        let year = show.firstAirDate.map { String($0.prefix(ShowsViewConstants.yearLength)) }
        let genres = show.genres.prefix(ShowDetailViewConstants.genreLimit).map(\.name)
        let seasons = String(AttributedString(localized: "^[\(show.numberOfSeasons) Season](inflect: true)").characters)
        let parts = ([year].compactMap { $0 } + genres + [seasons]).filter { !$0.isEmpty }
        return parts.joined(separator: " · ")
    }
}

#Preview {
    ScrollView {
        ShowHeroView(route: ShowRoute(id: OfflineConstants.Watching.severance, name: "Severance", posterPath: nil), show: nil)
    }
}
