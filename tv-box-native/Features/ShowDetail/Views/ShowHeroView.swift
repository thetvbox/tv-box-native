import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A stretchy full-bleed picture fading into the page, with the show's title art and facts at its foot, as its Home tile has them.
struct ShowHeroView: View {
    let route: ShowRoute
    let show: TmdbShowDetail?
    let logo: TmdbLogo?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var heightClass

    var body: some View {
        // The largest text takes its own room under the picture instead of climbing up it.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(ZStackLayout(alignment: .bottomLeading))
        layout {
            picture
            identity
        }
    }

    private var picture: some View {
        HeroLayout(maximumHeight: maximumHeight) {
            HeroArtwork(route: route, show: show)
                .extendsBackgroundUnderBars()
                .overlay { fade }
                .visualEffect { content, proxy in
                    let pull = max(0, proxy.frame(in: .scrollView(axis: .vertical)).minY)
                    return content.scaleEffect(1 + pull / max(proxy.size.height, 1), anchor: .bottom)
                }
        }
    }

    /// A phone on its side is short, so the picture leaves room for the next episode under it.
    private var maximumHeight: CGFloat {
        heightClass == .compact ? ShowDetailViewConstants.heroShortHeight : ShowDetailViewConstants.heroMaximumHeight
    }

    private var fade: some View {
        let page = Color(uiColor: .systemBackground)
        return LinearGradient(
            stops: [
                .init(color: page.opacity(0), location: ShowDetailViewConstants.heroFadeStart),
                .init(color: page.opacity(ShowDetailViewConstants.heroFadeMiddleOpacity), location: ShowDetailViewConstants.heroFadeMiddle),
                .init(color: page, location: ShowDetailViewConstants.heroFadeEnd)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            TitleArt(name: show?.name ?? route.name, logo: logo)
            if let facts {
                Text(verbatim: facts)
                    .font(.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .pageMargins()
        .padding(.bottom, Metrics.spacingTiny)
    }

    /// The first year and the number of seasons, joined by a middle dot; the genres are tags under the overview.
    private var facts: String? {
        guard let show else { return nil }
        let year = show.firstAirDate.map { String($0.prefix(ShowsViewConstants.yearLength)) }
        let seasons = String(AttributedString(localized: "^[\(show.numberOfSeasons) Season](inflect: true)").characters)
        let parts = ([year].compactMap { $0 } + [seasons]).filter { !$0.isEmpty }
        return parts.joined(separator: " · ")
    }
}

#Preview {
    ScrollView {
        ShowHeroView(
            route: ShowRoute(id: OfflineConstants.Watching.severance, name: "Severance", posterPath: nil), show: nil, logo: nil
        )
    }
}
