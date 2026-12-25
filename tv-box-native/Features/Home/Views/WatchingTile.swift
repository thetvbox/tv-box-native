import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// A show in progress as an artwork tile: where it streams, its name, the next episode, and a tick per episode of the season.
struct WatchingTile: View {
    let card: UpNextCard
    let zoom: Namespace.ID
    let actions: UpNextActions
    /// The next episode still to air, for a show waiting on it; its day shows over the name.
    var airing: UpcomingEpisode?
    /// Room at the top for the service's logo, growing with the text so they never overlap the details.
    @ScaledMetric(relativeTo: .caption) private var topInset = HomeViewConstants.tileTopInset
    @State private var addingToCalendar: UpcomingEpisode?

    var body: some View {
        NavigationLink(value: PeopleRoute.show(ShowRoute(card).zooming(from: zoomID))) {
            artwork
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.Home.card(card.id))
        .contextMenu {
            if let airing, isWaiting {
                Button("Add to Calendar", systemImage: HomeViewConstants.Symbol.addToCalendar) { addingToCalendar = airing }
            }
            UpNextMenu(card: card, actions: actions)
        } preview: {
            UpNextPreview(card: card)
        }
        .sheet(item: $addingToCalendar) { airing in
            CalendarEventEditor(airing: airing)
                .ignoresSafeArea()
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
        details
            .padding(Metrics.spacingSmall)
            .padding(.top, topInset)
            .frame(maxWidth: .infinity, minHeight: HomeViewConstants.tileMinimumHeight, maxHeight: .infinity, alignment: .bottomLeading)
            .background { CardBackdrop(card: card) }
            .overlay(alignment: .topLeading) { corner }
            .clipShape(.rect(cornerRadius: HomeViewConstants.tileCornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: HomeViewConstants.tileCornerRadius, style: .continuous)
                    .strokeBorder(.white.opacity(HomeViewConstants.tileEdgeOpacity), lineWidth: HomeViewConstants.tileEdgeWidth)
            }
            .contentShape(.rect(cornerRadius: HomeViewConstants.tileCornerRadius, style: .continuous))
            .matchedTransitionSource(id: zoomID, in: zoom)
    }

    /// The service's logo in the top-left corner, like an app icon.
    @ViewBuilder private var corner: some View {
        if let provider = card.provider {
            ProviderBadge(provider: provider, size: HomeViewConstants.tileLogoSize)
                .shadow(color: .black.opacity(HomeViewConstants.logoShadowOpacity), radius: HomeViewConstants.logoShadowRadius)
                .padding(Metrics.spacingSmall)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            eyebrow
            Text(card.name)
                .font(TextRole.cardTitle.font)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
            nextLine
                .font(TextRole.meta.font)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.numericText())
            if let progress = card.progress {
                let season = episode?.seasonNumber ?? progress.currentSeasonNumber
                TileProgress(progress: progress, season: season)
                    .padding(.top, Metrics.spacingXSmall)
            }
        }
        .foregroundStyle(.white)
    }

    /// Over the name, when a show waiting airs next, or what came out this week that you haven't started.
    private var eyebrow: some View {
        Group {
            if let airing, isWaiting {
                Label { AirDay(day: airing.day).text } icon: { Image(systemName: HomeViewConstants.Symbol.airs) }
            } else if let news = card.news {
                Label { news.title } icon: { Image(systemName: HomeViewConstants.Symbol.news) }
            }
        }
        .font(TextRole.eyebrow.font)
        .textCase(.uppercase)
    }

    /// "Next S2, E3 · Who Is Alive?", the episode that comes next; while it loads, a placeholder, or why it couldn't.
    @ViewBuilder private var nextLine: some View {
        if let episode, card.readyEpisode != nil || airing != nil {
            Text("\(Text("Next").fontWeight(.bold)) S\(episode.seasonNumber), E\(episode.episodeNumber) · \(episode.name)")
        } else if card.failedToLoad {
            Label("Couldn't load its episodes", systemImage: HomeViewConstants.Symbol.failed)
        } else {
            Text(verbatim: "S1, E1 · Loading episode")
                .redacted(reason: .placeholder)
        }
    }

    private var spoken: Text {
        let status = if let airing, isWaiting {
            Text("\(card.name), next \(EpisodeLine.spoken(airing.episode)), airs \(AirDay(day: airing.day).text)")
        } else {
            UpNextStatusLine.spoken(card)
        }
        guard let progress = card.progress else { return status }
        let season = episode?.seasonNumber ?? progress.currentSeasonNumber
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
