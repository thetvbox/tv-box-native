import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A show's wide artwork in the size and crop its Home tile has, so the tile grows into it, sharpening once the big version arrives.
struct HeroArtwork: View {
    let route: ShowRoute
    let show: TmdbShowDetail?

    var body: some View {
        Palette.quietFill
            .overlay {
                // The poster's colours, until there's wide artwork to show.
                if backdrop == nil {
                    RemoteImage(url: TmdbImage.poster(poster))
                        .blur(radius: show == nil ? ShowDetailViewConstants.heroPosterBlur : 0)
                }
            }
            .overlay { RemoteImage(url: TmdbImage.backdrop(backdrop, size: .w780)) }
            .overlay { RemoteImage(url: TmdbImage.backdrop(backdrop)) }
            .clipped()
            .accessibilityHidden(true)
    }

    private var backdrop: String? { show?.backdropPath ?? route.backdropPath }

    private var poster: String? { show?.posterPath ?? route.posterPath }
}

/// As tall as it's wide, like a Home tile, up to a limit on wide screens and a lower one on short ones.
struct HeroLayout: Layout {
    let maximumHeight: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        return CGSize(width: width, height: min(width, maximumHeight))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews { subview.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size)) }
    }
}

#Preview {
    HeroLayout(maximumHeight: ShowDetailViewConstants.heroMaximumHeight) {
        HeroArtwork(route: ShowRoute(id: OfflineConstants.Watching.severance, name: "Severance", posterPath: nil), show: nil)
    }
}
