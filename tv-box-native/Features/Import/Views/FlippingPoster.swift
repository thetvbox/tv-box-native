import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// The member's photo turning over, like a card, into the show's real poster.
struct FlippingPoster: View {
    /// The photo it was found in, or nil when the show was only named.
    let picture: Data?
    let posterPath: String?
    @State private var isRevealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Color.clear
            .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
            .overlay {
                if picture == nil || reduceMotion {
                    poster
                } else {
                    TurningCard(turn: isRevealed ? ImportViewConstants.Showcase.over : 0) { photo } back: { poster }
                }
            }
            .shadow(
                color: .black.opacity(ImportViewConstants.Showcase.shadowOpacity), radius: ImportViewConstants.Showcase.shadowRadius,
                y: Metrics.spacingXSmall
            )
            .sensoryFeedback(.success, trigger: isRevealed)
            .task {
                guard !isRevealed else { return }
                try? await Task.sleep(for: ImportViewConstants.Showcase.photoShows)
                withAnimation(ImportViewConstants.Showcase.flip) { isRevealed = true }
            }
            .accessibilityHidden(true)
    }

    @ViewBuilder private var photo: some View {
        if let picture {
            BroughtPicture(data: picture)
                .clipShape(.rect(cornerRadius: ShowsViewConstants.posterCornerRadius, style: .continuous))
                .overlay { ReadingGlow(cornerRadius: ShowsViewConstants.posterCornerRadius) }
        }
    }

    private var poster: some View {
        PosterImage(path: posterPath, size: .w500)
    }
}

extension View {
    /// The large poster's size: a share of the page, so what's below it shows on a small screen or beside very large words too.
    func showcasePosterSize() -> some View {
        containerRelativeFrame(.vertical) { height, _ in
            min(height * ImportViewConstants.showcasePosterShare,
                ImportViewConstants.showcasePosterWidth / ShowsViewConstants.posterAspectRatio)
        }
    }
}

/// Two sides of a card turning about its middle; the back shows from halfway round.
private struct TurningCard<Front: View, Back: View>: View, Animatable {
    var turn: Double
    @ViewBuilder let front: Front
    @ViewBuilder let back: Back

    nonisolated var animatableData: Double {
        get { turn }
        set { turn = newValue }
    }

    var body: some View {
        ZStack {
            front
                .opacity(turn < ImportViewConstants.Showcase.halfway ? 1 : 0)
            back
                .rotation3DEffect(.degrees(ImportViewConstants.Showcase.over), axis: (x: 0, y: 1, z: 0))
                .opacity(turn < ImportViewConstants.Showcase.halfway ? 0 : 1)
        }
        .rotation3DEffect(.degrees(turn), axis: (x: 0, y: 1, z: 0), perspective: ImportViewConstants.Showcase.perspective)
    }
}

#Preview {
    FlippingPoster(picture: Data(), posterPath: nil)
        .frame(width: ImportViewConstants.showcasePosterWidth)
}
