import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The tab bar's Up Next bar, like Music's mini player: the next episode to watch from anywhere, a tap to open it, a check to mark it.
struct UpNextAccessory: View {
    let card: UpNextCard
    let episode: TmdbEpisode
    let onOpen: () -> Void
    let onMark: () async -> Void
    @State private var marking = false
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            Button(action: onOpen) {
                HStack(spacing: Metrics.spacingSmall) {
                    PosterImage(path: card.posterPath, size: .w92, compact: true)
                        .frame(width: HomeViewConstants.accessoryPosterWidth)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(card.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        if placement != .inline {
                            EpisodeLine(episode: episode)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Up Next, \(card.name), \(EpisodeLine.spoken(episode))"))
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Opens the show")
            .accessibilityIdentifier(AccessibilityID.Home.upNext)
            Button {
                Task {
                    marking = true
                    await onMark()
                    marking = false
                }
            } label: {
                Image(systemName: marking ? HomeViewConstants.Symbol.marking : HomeViewConstants.Symbol.markWatched)
                    .font(.body.weight(.bold))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: Metrics.minimumTapTarget, height: Metrics.minimumTapTarget)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .allowsHitTesting(!marking)
            .accessibilityLabel(Text("Mark Season \(episode.seasonNumber), Episode \(episode.episodeNumber) Watched"))
            .accessibilityRemoveTraits(.isSelected)
            .accessibilityIdentifier(AccessibilityID.Home.upNextMark)
        }
        .padding(.leading, Metrics.spacingSmall)
        .padding(.trailing, Metrics.spacingTiny)
        .dynamicTypeSize(...HomeViewConstants.accessoryLargestType)
        .accessibilityShowsLargeContentViewer {
            Label(card.name, systemImage: HomeViewConstants.Symbol.openShow)
        }
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.home(for: AppUser.sample().id)
    VStack {
        if let card = model.upNext, let episode = card.readyEpisode {
            UpNextAccessory(card: card, episode: episode, onOpen: {}, onMark: {})
        }
    }
    .task { await model.load() }
}
