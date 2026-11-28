import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// What a show in progress can do: mark its episode, ask for the day it was watched, open the show, play it, or leave Up Next.
struct UpNextActions {
    let mark: (Int, WatchDate) async -> Void
    let chooseDate: (UpNextCard) -> Void
    let open: (UpNextCard) -> Void
    /// Opens the show in its streaming app, which picks up where the member left off.
    let play: (UpNextCard) -> Void
    let hide: (Int) -> Void
}

/// The round play button beside the check, opening the show in the app of the service it streams on.
struct UpNextPlayButton: View {
    let card: UpNextCard
    let provider: ResolvedProvider
    let size: CGFloat
    let actions: UpNextActions

    var body: some View {
        Button {
            actions.play(card)
        } label: {
            Image(systemName: HomeViewConstants.Symbol.play)
                .font(.body.weight(.bold))
                .frame(width: size, height: size)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel(Text("Play on \(provider.name)"))
        .accessibilityIdentifier(AccessibilityID.Home.play(card.id))
    }
}

/// The round check that marks a show's next episode watched, filled with the accent, spinning into a filled check while it saves.
struct UpNextMarkButton: View {
    let card: UpNextCard
    let episode: TmdbEpisode
    let size: CGFloat
    let actions: UpNextActions
    @State private var marking = false

    var body: some View {
        Button {
            Task {
                marking = true
                await actions.mark(card.id, .now)
                marking = false
            }
        } label: {
            Image(systemName: marking ? HomeViewConstants.Symbol.marking : HomeViewConstants.Symbol.markWatched)
                .font(.body.weight(.bold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: size, height: size)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.circle)
        .tint(Palette.prominentFill)
        .allowsHitTesting(!marking)
        .accessibilityLabel(Text("Mark Season \(episode.seasonNumber), Episode \(episode.episodeNumber) Watched"))
        .accessibilityRemoveTraits(.isSelected)
        .accessibilityIdentifier(AccessibilityID.Home.markNext(card.id))
    }
}

/// A show's long-press menu on Home: mark the episode now, on a day, or on a day unknown, open the show, or leave Up Next.
struct UpNextMenu: View {
    let card: UpNextCard
    let actions: UpNextActions

    var body: some View {
        if let episode = card.readyEpisode {
            Button {
                Task { await actions.mark(card.id, .now) }
            } label: {
                Label {
                    Text("Mark S\(episode.seasonNumber), E\(episode.episodeNumber) Watched")
                } icon: {
                    Image(systemName: ShowsViewConstants.Symbol.watched)
                }
            }
            Button("Watched On…", systemImage: ShowsViewConstants.Symbol.calendar) { actions.chooseDate(card) }
            Button("Watched, Date Unknown", systemImage: ShowsViewConstants.Symbol.unknownDate) {
                Task { await actions.mark(card.id, .unknown) }
            }
        }
        if let provider = card.provider {
            Button("Play on \(provider.name)", systemImage: HomeViewConstants.Symbol.play) { actions.play(card) }
        }
        Button("Go to Show", systemImage: HomeViewConstants.Symbol.openShow) { actions.open(card) }
        Divider()
        Button("Remove from Continue Watching", systemImage: HomeViewConstants.Symbol.hide, role: .destructive) {
            actions.hide(card.id)
        }
    }
}
