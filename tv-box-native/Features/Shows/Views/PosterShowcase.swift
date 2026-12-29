import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// The poster's own colours, blurred, behind the top of the page and gone before the words start.
struct PosterBackdrop: View {
    let posterPath: String?

    var body: some View {
        RemoteImage(url: TmdbImage.poster(posterPath, size: .w342))
            .frame(height: ShowsViewConstants.Showcase.backdropHeight)
            .blur(radius: ShowsViewConstants.Showcase.backdropBlur, opaque: true)
            .opacity(ShowsViewConstants.Showcase.backdropOpacity)
            .mask { LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom) }
            // Reaches past the sides and up behind the toolbar, so its colour has no edge there, even beside iPhone Duo's camera.
            .containerRelativeFrame(.horizontal) { width, _ in width + ShowsViewConstants.Showcase.backdropSpill }
            .padding(.top, -ShowsViewConstants.Showcase.backdropRise)
            .accessibilityHidden(true)
    }
}

extension View {
    /// The large poster's size: a share of the page, so what's below it shows on a small screen or beside very large words too.
    func showcasePosterSize(isLarge: Bool = false) -> some View {
        typealias Showcase = ShowsViewConstants.Showcase
        return containerRelativeFrame(.vertical) { height, _ in
            min(height * (isLarge ? Showcase.largePosterShare : Showcase.posterShare),
                (isLarge ? Showcase.largePosterWidth : Showcase.posterWidth) / ShowsViewConstants.posterAspectRatio)
        }
    }

    /// The soft shadow that lifts a large poster off its page.
    func showcaseShadow() -> some View {
        shadow(
            color: .black.opacity(ShowsViewConstants.Showcase.shadowOpacity), radius: ShowsViewConstants.Showcase.shadowRadius,
            y: Metrics.spacingXSmall
        )
    }
}

#Preview {
    ScrollView {
        PosterImage(path: nil, size: .w500)
            .showcasePosterSize()
            .showcaseShadow()
            .frame(maxWidth: .infinity)
            .background(alignment: .top) { PosterBackdrop(posterPath: nil) }
    }
}
