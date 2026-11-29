import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// Every show in progress at once, no sideways scrolling: what's ready to watch, what airs soon, and what's caught up.
struct WatchingSections: View {
    let model: HomeModel
    let zoom: Namespace.ID
    let actions: UpNextActions
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let ready = model.continueWatching
        let airing = airingSoon(after: ready)
        let caughtUp = model.waiting
        VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            if !ready.isEmpty || !airing.isEmpty {
                WatchingSummary(ready: ready.count, airing: airing.count)
            }
            if !ready.isEmpty {
                section("Up Next", id: AccessibilityID.Home.nowWatching) {
                    ForEach(ready) { card in
                        WatchingTile(card: card, zoom: zoom, actions: actions)
                    }
                }
            }
            if !airing.isEmpty {
                section("Airing Soon", id: AccessibilityID.Home.comingUp) {
                    ForEach(airing, id: \.card.id) { pair in
                        WatchingTile(card: pair.card, zoom: zoom, actions: actions, airing: pair.episode)
                    }
                }
            }
            if !caughtUp.isEmpty {
                CaughtUpGrid(cards: caughtUp, zoom: zoom, actions: actions)
            }
        }
    }

    /// The shows waiting on a dated episode, soonest first; one with an episode ready already sits in Up Next.
    private func airingSoon(after ready: [UpNextCard]) -> [(card: UpNextCard, episode: UpcomingEpisode)] {
        let readyIDs = Set(ready.map(\.id))
        let cards = Dictionary(model.cards.map { ($0.id, $0) }) { first, _ in first }
        return model.upcoming.compactMap { upcoming in
            guard !readyIDs.contains(upcoming.showID), let card = cards[upcoming.showID] else { return nil }
            return (card, upcoming)
        }
    }

    private func section(_ title: LocalizedStringKey, id: String, @ViewBuilder tiles: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader(title)
            TileGrid(minimumWidth: minimumWidth, spacing: Metrics.spacingSmall) {
                tiles()
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(id)
        }
    }

    /// Two across on a phone and more on an iPad; one across at the largest text sizes, so names still fit.
    private var minimumWidth: CGFloat {
        typeSize.isAccessibilitySize ? HomeViewConstants.largeTileMinimumWidth : HomeViewConstants.tileMinimumWidth
    }
}

/// One line under the greeting that says what's waiting at a glance, before the tiles themselves.
private struct WatchingSummary: View {
    let ready: Int
    let airing: Int

    var body: some View {
        AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingMedium)) {
            if ready > 0 {
                Label { Text("\(ready) ready to watch") } icon: {
                    Image(systemName: HomeViewConstants.Symbol.ready)
                }
            }
            if airing > 0 {
                Label { Text("\(airing) airing soon") } icon: {
                    Image(systemName: HomeViewConstants.Symbol.airs)
                }
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Palette.secondaryText)
        .padding(.horizontal, Metrics.spacingMedium)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityID.Home.summary)
    }
}

/// Shows with nothing to watch until a new season is announced, as small posters so they stay in view without taking over.
private struct CaughtUpGrid: View {
    let cards: [UpNextCard]
    let zoom: Namespace.ID
    let actions: UpNextActions
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Caught Up")
            TileGrid(minimumWidth: minimumWidth, spacing: Metrics.spacingSmall) {
                ForEach(cards) { card in
                    NavigationLink(value: PeopleRoute.show(ShowRoute(card).zooming(from: HomeViewConstants.cardZoom(card.id)))) {
                        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                            PosterImage(path: card.posterPath, size: .w185)
                                .matchedTransitionSource(id: HomeViewConstants.cardZoom(card.id), in: zoom)
                            Text(card.name)
                                .font(.caption.weight(.semibold))
                                .lineLimit(HomeViewConstants.nameLineLimit)
                        }
                        .frame(maxHeight: .infinity, alignment: .top)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(UpNextStatusLine.spoken(card))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(AccessibilityID.Home.card(card.id))
                    .contextMenu { UpNextMenu(card: card, actions: actions) }
                }
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.caughtUp)
        }
    }

    private var minimumWidth: CGFloat {
        typeSize.isAccessibilitySize ? HomeViewConstants.largeTileMinimumWidth : HomeViewConstants.caughtUpMinimumWidth
    }
}

/// Home before its shows arrive: a grid of quiet tiles where they'll be, so the page doesn't jump when they land.
struct HomePlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            Text(verbatim: "Up Next")
                .textRole(.sectionTitle)
            TileGrid(minimumWidth: HomeViewConstants.tileMinimumWidth, spacing: Metrics.spacingSmall) {
                ForEach(0..<HomeViewConstants.placeholderTileCount, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: HomeViewConstants.tileCornerRadius, style: .continuous)
                        .fill(Palette.quietFill)
                        .frame(height: HomeViewConstants.tileMinimumHeight)
                }
            }
        }
        .redacted(reason: .placeholder)
        .padding(.horizontal, Metrics.spacingMedium)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading your shows")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, play: { _ in }, hide: { _ in })
    NavigationStack {
        ScrollView {
            if model.cards.isEmpty {
                HomePlaceholder()
            } else {
                WatchingSections(model: model, zoom: zoom, actions: actions)
            }
        }
    }
    .task { await model.load() }
}
