import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The episode to watch next, like Up Next in the TV app: tap it to find it in the list, check it off, or play it in its app.
struct NextEpisodeCard: View {
    let model: ShowDetailModel
    let episode: TmdbEpisode
    let onJump: () -> Void
    let onChooseDate: () -> Void
    @State private var marking = false

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            HStack(spacing: Metrics.spacingSmall) {
                Button(action: onJump) {
                    HStack(spacing: Metrics.spacingSmall) {
                        EpisodeStill(episode: episode, backdropPath: model.show?.backdropPath)
                            .frame(width: ShowDetailViewConstants.nextStillWidth)
                        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                            Text("Up Next · S\(episode.seasonNumber), E\(episode.episodeNumber)")
                                .textRole(.eyebrow)
                                .foregroundStyle(Palette.accent)
                            Text(episode.name)
                                .textRole(.rowTitle)
                                .lineLimit(ShowDetailViewConstants.episodeNameLineLimit)
                                .multilineTextAlignment(.leading)
                            if let runtime = episode.runtime, runtime > 0 {
                                Text("\(runtime) min")
                                    .textRole(.meta)
                                    .foregroundStyle(Palette.secondaryText)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Up Next, Season \(episode.seasonNumber), Episode \(episode.episodeNumber), \(episode.name)"))
                .accessibilityHint(Text("Scrolls to the episode."))
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.nextUp)
                markButton
            }
            if let link = model.watchLink {
                WatchOnButton(link: link)
            }
        }
        .padding(Metrics.spacingSmall)
        .background(Palette.quietFill, in: .rect(cornerRadius: ShowDetailViewConstants.nextCardCornerRadius, style: .continuous))
    }

    /// Marks the episode watched today with a tap, like the check on Home's cards; a long press offers another day.
    private var markButton: some View {
        Button {
            Task {
                marking = true
                await model.markWatched(episode, on: .now)
                marking = false
            }
        } label: {
            Image(systemName: marking ? ShowsViewConstants.Symbol.watched : ShowDetailViewConstants.Symbol.markNext)
                .font(.body.weight(.bold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: ShowDetailViewConstants.nextMarkSize, height: ShowDetailViewConstants.nextMarkSize)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.circle)
        .tint(Palette.prominentFill)
        .allowsHitTesting(!marking)
        .contextMenu {
            WatchDateMenuItems(onPick: { date in Task { await model.markWatched(episode, on: date) } }, onChooseDate: onChooseDate)
        }
        .accessibilityLabel(Text("Mark Season \(episode.seasonNumber), Episode \(episode.episodeNumber) Watched"))
        .accessibilityIdentifier(AccessibilityID.ShowDetail.markNextUp)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    List {
        if let next = model.nextUp {
            NextEpisodeCard(model: model, episode: next, onJump: {}, onChooseDate: {})
        }
    }
    .task { await model.load() }
}
