import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The long-press preview of a Continue Watching card: the artwork, the next episode, and what it's about.
struct UpNextPreview: View {
    let card: UpNextCard
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CardBackdrop(card: card)
                .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(card.name)
                    .font(.headline)
                if let episode = card.status?.episode {
                    EpisodeLine(episode: episode)
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                    // At the largest text sizes the summary would outgrow the preview, which the system then crops at both sides.
                    if let overview = episode.overview, !overview.isEmpty, !typeSize.isAccessibilitySize {
                        Text(overview)
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(Metrics.spacingMedium)
        }
        .frame(width: HomeViewConstants.previewWidth)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    VStack {
        if let card = model.cards.first { UpNextPreview(card: card) }
    }
    .task { await model.load() }
}
