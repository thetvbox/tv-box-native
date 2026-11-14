import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The long-press preview of a Now Watching card: the artwork, the next episode, and what it's about.
struct UpNextPreview: View {
    let card: UpNextCard

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CardBackdrop(card: card, drifts: false)
                .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(card.name)
                    .font(.headline)
                if let episode = card.status?.episode {
                    EpisodeLine(episode: episode)
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                    if let overview = episode.overview, !overview.isEmpty {
                        Text(overview)
                            .font(.footnote)
                            .lineLimit(HomeViewConstants.previewOverviewLines)
                    }
                }
            }
            .padding(Metrics.spacingMedium)
        }
        .frame(width: HomeViewConstants.previewWidth)
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.home(for: AppUser.sample().id)
    VStack {
        if let card = model.cards.first { UpNextPreview(card: card) }
    }
    .task { await model.load() }
}
