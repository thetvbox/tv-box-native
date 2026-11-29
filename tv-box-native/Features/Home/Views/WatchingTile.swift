import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// A show in progress as an artwork tile in Home's grid: its name, the next episode, how far through the season, and a check.
struct WatchingTile: View {
    let card: UpNextCard
    let zoom: Namespace.ID
    let actions: UpNextActions
    /// The next episode still to air, for a show waiting on it; its day shows on the tile.
    var airing: UpcomingEpisode?
    /// Room at the top for the New badge and the check, growing with the badge's text so the two never overlap the details.
    @ScaledMetric(relativeTo: .caption) private var topInset = HomeViewConstants.tileMarkSize

    var body: some View {
        NavigationLink(value: PeopleRoute.show(ShowRoute(card).zooming(from: zoomID))) {
            artwork
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.Home.card(card.id))
        .overlay(alignment: .topTrailing) {
            if let episode = card.readyEpisode {
                UpNextMarkButton(card: card, episode: episode, size: HomeViewConstants.tileMarkSize, actions: actions)
                    .padding(Metrics.spacingXSmall)
                    .transition(.scale.combined(with: .opacity))
            }
        }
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

    private var artwork: some View {
        details
            .padding(Metrics.spacingSmall)
            .padding(.top, topInset)
            .frame(maxWidth: .infinity, minHeight: HomeViewConstants.tileMinimumHeight, maxHeight: .infinity, alignment: .bottomLeading)
            .background { CardBackdrop(card: card, drifts: false) }
            .overlay(alignment: .topLeading) { badge }
            .clipShape(.rect(cornerRadius: HomeViewConstants.tileCornerRadius, style: .continuous))
            .contentShape(.rect(cornerRadius: HomeViewConstants.tileCornerRadius, style: .continuous))
            .matchedTransitionSource(id: zoomID, in: zoom)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            // The day an episode still to air comes out, as an eyebrow over the name; it wraps rather than clips at large text.
            if let airing, card.readyEpisode == nil {
                Label { AirDay(day: airing.day).text } icon: { Image(systemName: HomeViewConstants.Symbol.airs) }
                    .font(.caption.weight(.heavy))
                    .textCase(.uppercase)
            }
            if let provider = card.provider {
                ProviderBadge(provider: provider, size: HomeViewConstants.tileLogoSize)
                    .padding(.bottom, Metrics.spacingTiny)
            }
            Text(card.name)
                .font(.headline)
                .multilineTextAlignment(.leading)
            statusLine
                .font(.caption.weight(.semibold))
                .contentTransition(.numericText())
            if let fraction = card.seasonFraction {
                SeasonBar(fraction: fraction)
                    .padding(.top, Metrics.spacingTiny)
            }
        }
        .foregroundStyle(.white)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    /// The next episode to watch, or for a show waiting on one, the episode to come; its day sits in the badge above.
    @ViewBuilder private var statusLine: some View {
        if let airing, card.readyEpisode == nil {
            EpisodeLine(episode: airing.episode)
        } else {
            UpNextStatusLine(card: card)
        }
    }

    private var spoken: Text {
        guard let airing, card.readyEpisode == nil else { return UpNextStatusLine.spoken(card) }
        return Text("\(card.name), \(EpisodeLine.spoken(airing.episode)), airs \(AirDay(day: airing.day).text)")
    }

    /// New for an episode out this week, in the corner opposite the check.
    @ViewBuilder private var badge: some View {
        if card.hasNewEpisode {
            Badge(Text("New"))
                .padding(Metrics.spacingXSmall)
                .accessibilityHidden(true)
        }
    }
}

/// How much of the season in progress is watched, as a thin white bar on the artwork.
private struct SeasonBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(HomeViewConstants.progressTrackOpacity))
                Capsule().fill(.white)
                    .frame(width: max(proxy.size.width * fraction, HomeViewConstants.progressMinimumWidth))
            }
        }
        .frame(height: HomeViewConstants.tileProgressHeight)
        .accessibilityHidden(true)
    }
}

extension UpNextCard {
    /// How much of the season in progress is watched, from 0 to 1, once its seasons have loaded.
    var seasonFraction: Double? {
        guard let left = episodesLeftInSeason, let progress,
              let total = progress.segments.first(where: { $0.seasonNumber == progress.currentSeasonNumber })?.total, total > 0
        else { return nil }
        return Double(total - left) / Double(total)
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
