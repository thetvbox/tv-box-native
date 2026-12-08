import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// A show in progress in Home's grid: its wide artwork with where it streams, then its name, the next episode, and a thin line
/// of progress through the season underneath, like the TV app's Up Next, so nothing sits on top of the picture but the logo.
struct WatchingTile: View {
    let card: UpNextCard
    let zoom: Namespace.ID
    let actions: UpNextActions
    /// The next episode still to air, for a show waiting on it; its day shows on the artwork.
    var airing: UpcomingEpisode?

    var body: some View {
        NavigationLink(value: PeopleRoute.show(ShowRoute(card).zooming(from: zoomID))) {
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                artwork
                details
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.Home.card(card.id))
        .contextMenu {
            UpNextMenu(card: card, actions: actions)
        } preview: {
            UpNextPreview(card: card)
        }
        .motionSensitiveAnimation(.snappy, value: card.status)
    }

    private var zoomID: String {
        HomeViewConstants.cardZoom(card.id)
    }

    /// The episode the tile is about: the next one to watch, or for a show waiting, the next one to air.
    private var episode: TmdbEpisode? {
        card.readyEpisode ?? airing?.episode ?? card.status?.episode
    }

    private var isWaiting: Bool {
        airing != nil && card.readyEpisode == nil
    }

    private var artwork: some View {
        CardBackdrop(card: card)
            .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
            .overlay(alignment: .top) { corners }
            .clipShape(.rect(cornerRadius: HomeViewConstants.tileCornerRadius, style: .continuous))
            .matchedTransitionSource(id: zoomID, in: zoom)
    }

    /// The service's logo in the top-left corner, like an app icon, and New or the day it airs in the top-right.
    private var corners: some View {
        HStack(alignment: .top) {
            if let provider = card.provider {
                ProviderBadge(provider: provider, size: HomeViewConstants.tileLogoSize)
            }
            Spacer(minLength: 0)
            if let airing, isWaiting {
                Badge(AirDay(day: airing.day).text)
            } else if card.hasNewEpisode {
                Badge(Text("New"))
            }
        }
        .padding(Metrics.spacingXSmall)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(card.name)
                .font(.subheadline.weight(.semibold))
                .lineLimit(HomeViewConstants.nameLineLimit)
                .multilineTextAlignment(.leading)
            nextLine
                .font(.footnote)
                .foregroundStyle(Palette.secondaryText)
                .lineLimit(1)
                .contentTransition(.numericText())
            if let progress = card.progress, !isWaiting {
                TileProgress(progress: progress, season: episode?.seasonNumber ?? progress.currentSeasonNumber)
                    .padding(.top, Metrics.spacingTiny)
            }
        }
        .foregroundStyle(Color.primary)
    }

    /// "S2 · E3 · Who Is Alive?", the episode that comes next; while it loads, a placeholder, or why it couldn't.
    @ViewBuilder private var nextLine: some View {
        if let episode, card.readyEpisode != nil || airing != nil {
            EpisodeLine(episode: episode)
        } else if card.failedToLoad {
            Label("Couldn't load its episodes", systemImage: HomeViewConstants.Symbol.failed)
        } else {
            Text(verbatim: "S1 · E1 · Loading episode")
                .redacted(reason: .placeholder)
        }
    }

    private var spoken: Text {
        let status = if let airing, isWaiting {
            Text("\(card.name), next \(EpisodeLine.spoken(airing.episode)), airs \(AirDay(day: airing.day).text)")
        } else {
            UpNextStatusLine.spoken(card)
        }
        guard let progress = card.progress, let season = episode?.seasonNumber else { return status }
        return Text("\(status), \(TileProgress.spoken(progress, season: season))")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, play: { _ in }, hide: { _ in })
    NavigationStack {
        ScrollView {
            TileGrid(minimumWidth: HomeViewConstants.tileMinimumWidth, spacing: Metrics.spacingSmall) {
                ForEach(model.cards) { card in
                    WatchingTile(card: card, zoom: zoom, actions: actions)
                }
            }
            .padding()
        }
    }
    .task { await model.load() }
}
