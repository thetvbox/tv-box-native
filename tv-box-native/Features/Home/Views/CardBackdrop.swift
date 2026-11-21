import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// A show's wide artwork, darkened toward the bottom so white text on it stays readable; it drifts as its card scrolls.
struct CardBackdrop: View {
    let card: UpNextCard
    var drifts = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let drift = drifting ? HomeViewConstants.driftDistance : 0
        base
            .overlay {
                RemoteImage(url: url)
                .scaleEffect(drifting ? HomeViewConstants.driftScale : 1)
                .scrollTransition(axis: .horizontal) { content, phase in
                    content.offset(x: phase.value * -drift)
                }
            }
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

    private var drifting: Bool {
        drifts && !reduceMotion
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
                .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
        }
    }
    .task { await model.load() }
}
