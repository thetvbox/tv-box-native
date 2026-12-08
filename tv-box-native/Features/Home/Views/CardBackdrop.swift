import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// A show's wide artwork, a quiet fill while it loads, or the app's blue for a show TMDB has no artwork for yet.
struct CardBackdrop: View {
    let card: UpNextCard

    var body: some View {
        base
            .overlay { RemoteImage(url: url) }
            .clipped()
            .accessibilityHidden(true)
    }

    @ViewBuilder private var base: some View {
        if let show = card.show, show.backdropPath == nil, show.posterPath == nil {
            Rectangle().fill(Palette.prominentFill.gradient)
        } else {
            Palette.quietFill
        }
    }

    /// The wide backdrop once the show has loaded, or its poster when TMDB has no backdrop.
    private var url: URL? {
        guard let show = card.show else { return nil }
        if let backdrop = show.backdropPath { return TmdbImage.backdrop(backdrop, size: .w780) }
        return TmdbImage.poster(show.posterPath, size: .w780)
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
