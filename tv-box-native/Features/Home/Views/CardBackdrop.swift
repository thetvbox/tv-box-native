import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// A show's wide artwork, darkened toward the bottom so white text on it stays readable.
struct CardBackdrop: View {
    let card: UpNextCard

    var body: some View {
        base
            .overlay { RemoteImage(url: url) }
            .overlay { scrim }
            .clipped()
            .accessibilityHidden(true)
    }

    /// Black behind artwork on its way, or the app's blue for a show TMDB has no artwork for yet.
    @ViewBuilder private var base: some View {
        if let show = card.show, show.backdropPath == nil, show.posterPath == nil {
            Rectangle().fill(Palette.prominentFill.gradient)
        } else {
            Color.black
        }
    }

    /// The wide backdrop once the show has loaded, or its poster when TMDB has no backdrop.
    private var url: URL? {
        guard let show = card.show else { return nil }
        if let backdrop = show.backdropPath { return TmdbImage.backdrop(backdrop, size: .w780) }
        return TmdbImage.poster(show.posterPath, size: .w780)
    }

    private var scrim: some View {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(HomeViewConstants.scrimTopOpacity), location: 0),
                .init(color: .black.opacity(HomeViewConstants.scrimMiddleOpacity), location: HomeViewConstants.scrimMiddle),
                .init(color: .black.opacity(HomeViewConstants.scrimBottomOpacity), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    VStack {
        if let card = model.cards.first {
            CardBackdrop(card: card)
                .frame(height: HomeViewConstants.tileMinimumHeight)
        }
    }
    .task { await model.load() }
}
