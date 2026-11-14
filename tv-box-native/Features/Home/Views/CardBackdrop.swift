import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxHome

/// A show's wide artwork, darkened toward the bottom so white text on it stays readable; it drifts as its card scrolls.
struct CardBackdrop: View {
    let card: UpNextCard
    var drifts = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let drift = drifting ? HomeViewConstants.driftDistance : 0
        Color.black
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
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.home(for: AppUser.sample().id)
    VStack {
        if let card = model.cards.first {
            CardBackdrop(card: card)
                .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
        }
    }
    .task { await model.load() }
}
