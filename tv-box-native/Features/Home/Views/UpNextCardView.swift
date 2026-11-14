import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// What a Now Watching card can do: mark its episode, ask for the day it was watched, open the show, or leave Now Watching.
struct UpNextActions {
    let mark: (Int, WatchDate) async -> Void
    let chooseDate: (UpNextCard) -> Void
    let open: (UpNextCard) -> Void
    let hide: (Int) -> Void
}

/// A wide artwork card for a show in progress: its next episode, a capsule per season, and a button that checks the episode off.
struct UpNextCardView: View {
    let card: UpNextCard
    let zoom: Namespace.ID
    let actions: UpNextActions
    @State private var marking = false

    var body: some View {
        NavigationLink(value: PeopleRoute.show(ShowRoute(card).zooming(from: HomeViewConstants.cardZoom(card.id)))) {
            artwork
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.Home.card(card.id))
        .overlay(alignment: .bottomTrailing) {
            if let episode = card.readyEpisode {
                markButton(episode)
                    .padding(Metrics.spacingMedium)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .contextMenu {
            menu
        } preview: {
            UpNextPreview(card: card)
        }
        .motionSensitiveAnimation(.snappy, value: card.status)
    }

    private var artwork: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
            details
                .padding(Metrics.spacingMedium)
                .padding(.trailing, card.readyEpisode == nil ? 0 : HomeViewConstants.markButtonSize + Metrics.spacingXSmall)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { CardBackdrop(card: card) }
        .overlay(alignment: .topLeading) { badges }
        .clipShape(.rect(cornerRadius: HomeViewConstants.cardCornerRadius, style: .continuous))
        .contentShape(.rect(cornerRadius: HomeViewConstants.cardCornerRadius, style: .continuous))
        .matchedTransitionSource(id: HomeViewConstants.cardZoom(card.id), in: zoom)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(card.name)
                .font(.title3.weight(.bold))
                .lineLimit(HomeViewConstants.nameLineLimit)
            status
                .font(.subheadline)
                .contentTransition(.numericText())
            if let segments = card.progress?.segments, !segments.isEmpty {
                SeasonCapsules(segments: segments, onArtwork: true)
                    .padding(.top, Metrics.spacingXSmall)
            }
        }
        .foregroundStyle(.white)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(card.name), \(spokenStatus)"))
    }

    @ViewBuilder private var status: some View {
        switch card.status {
        case .ready(let episode, _):
            EpisodeLine(episode: episode)
        case .airs(let episode, let day?):
            Text("S\(episode.seasonNumber), E\(episode.episodeNumber) · Airs \(AirDay(day: day).text)")
        case .airs(let episode, nil):
            Text("S\(episode.seasonNumber), E\(episode.episodeNumber) · Coming Soon")
        case .caughtUp:
            Text("All Caught Up")
        case nil where card.failedToLoad:
            Label("Couldn't load its episodes", systemImage: HomeViewConstants.Symbol.failed)
        case nil:
            Text(verbatim: "S1, E1 · Loading episode")
                .redacted(reason: .placeholder)
        }
    }

    /// The status line in full words, for VoiceOver.
    private var spokenStatus: Text {
        switch card.status {
        case .ready(let episode, _):
            EpisodeLine.spoken(episode)
        case .airs(let episode, let day?):
            Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber), airs \(AirDay(day: day).text)")
        case .airs(let episode, nil):
            Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber), coming soon")
        case .caughtUp:
            Text("All Caught Up")
        case nil where card.failedToLoad:
            Text("Couldn't load its episodes")
        case nil:
            Text("Loading")
        }
    }

    @ViewBuilder private var badges: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            if card.hasNewEpisode {
                Text("New Episode")
                    .font(.caption.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Metrics.spacingXSmall)
                    .padding(.vertical, Metrics.spacingTiny)
                    .glassEffect(.regular.tint(Palette.prominentFill), in: .capsule)
            }
            Spacer(minLength: 0)
            if let provider = card.provider {
                ProviderBadge(provider: provider)
            }
        }
        .padding(Metrics.spacingSmall)
    }

    private func markButton(_ episode: TmdbEpisode) -> some View {
        Button {
            mark(.now)
        } label: {
            Image(systemName: marking ? HomeViewConstants.Symbol.marking : HomeViewConstants.Symbol.markWatched)
                .font(.title3.weight(.bold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: HomeViewConstants.markButtonSize, height: HomeViewConstants.markButtonSize)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.circle)
        .tint(Palette.prominentFill)
        .allowsHitTesting(!marking)
        .accessibilityLabel(Text("Mark Season \(episode.seasonNumber), Episode \(episode.episodeNumber) Watched"))
        .accessibilityRemoveTraits(.isSelected)
        .accessibilityIdentifier(AccessibilityID.Home.markNext(card.id))
    }

    @ViewBuilder private var menu: some View {
        if let episode = card.readyEpisode {
            Button {
                mark(.now)
            } label: {
                Label {
                    Text("Mark S\(episode.seasonNumber), E\(episode.episodeNumber) Watched")
                } icon: {
                    Image(systemName: ShowsViewConstants.Symbol.watched)
                }
            }
            Button("Watched On…", systemImage: ShowsViewConstants.Symbol.calendar) { actions.chooseDate(card) }
            Button("Watched, Date Unknown", systemImage: ShowsViewConstants.Symbol.unknownDate) { mark(.unknown) }
        }
        Button("Go to Show", systemImage: HomeViewConstants.Symbol.openShow) { actions.open(card) }
        Divider()
        Button("Remove from Now Watching", systemImage: HomeViewConstants.Symbol.hide, role: .destructive) {
            actions.hide(card.id)
        }
    }

    private func mark(_ date: WatchDate) {
        Task {
            marking = true
            await actions.mark(card.id, date)
            marking = false
        }
    }
}

/// A streaming service's logo in the corner of a card, named for VoiceOver.
private struct ProviderBadge: View {
    let provider: ResolvedProvider

    var body: some View {
        RemoteImage(url: TmdbImage.providerLogo(provider.logoPath))
            .frame(width: HomeViewConstants.logoSize, height: HomeViewConstants.logoSize)
            .clipShape(.rect(cornerRadius: HomeViewConstants.logoCornerRadius, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Streaming on \(provider.name)"))
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.home(for: AppUser.sample().id)
    @Previewable @Namespace var zoom
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, hide: { _ in })
    NavigationStack {
        if let card = model.cards.first {
            UpNextCardView(card: card, zoom: zoom, actions: actions)
                .padding()
        }
    }
    .task { await model.load() }
}
