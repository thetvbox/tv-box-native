import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// Every show in progress at once, no sideways scrolling: what to watch next, what airs soon, and what's caught up.
struct WatchingSections: View {
    let sections: HomeSections
    let zoom: Namespace.ID
    let actions: UpNextActions
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let ready = sections.continueWatching
        let airing = airingSoon(after: ready)
        let caughtUp = sections.waiting
        VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
            if !ready.isEmpty {
                section("Continue Watching", id: AccessibilityID.Home.continueWatching) {
                    ForEach(ready) { card in
                        WatchingTile(card: card, zoom: zoom, actions: actions)
                    }
                }
            }
            if !airing.isEmpty {
                section("Airing Soon", id: AccessibilityID.Home.airingSoon) {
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

    /// The shows waiting on a dated episode, soonest first; one with an episode out already sits in Continue Watching.
    private func airingSoon(after ready: [UpNextCard]) -> [(card: UpNextCard, episode: UpcomingEpisode)] {
        let readyIDs = Set(ready.map(\.id))
        let cards = Dictionary(sections.cards.map { ($0.id, $0) }) { first, _ in first }
        return sections.upcoming.compactMap { upcoming in
            guard !readyIDs.contains(upcoming.showID), let card = cards[upcoming.showID] else { return nil }
            return (card, upcoming)
        }
    }

    private func section(_ title: LocalizedStringKey, id: String, @ViewBuilder tiles: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader(title)
            TileGrid(minimumWidth: minimumWidth, spacing: Metrics.spacingMedium) {
                tiles()
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(id)
        }
    }

    /// Two across on a phone and bigger tiles on a wide screen; one across at the largest text sizes, so names still fit.
    private var minimumWidth: CGFloat {
        if typeSize.isAccessibilitySize { return HomeViewConstants.largeTileMinimumWidth }
        return Metrics.artwork(HomeViewConstants.tileMinimumWidth, in: sizeClass)
    }
}

/// Shows with nothing to watch until a new season is announced, as posters in the same grid the watchlist uses.
private struct CaughtUpGrid: View {
    let cards: [UpNextCard]
    let zoom: Namespace.ID
    let actions: UpNextActions
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Caught Up")
            TileGrid(minimumWidth: minimumWidth, spacing: Metrics.spacingSmall) {
                ForEach(cards) { card in
                    NavigationLink(value: PeopleRoute.show(ShowRoute(card).zooming(from: HomeViewConstants.cardZoom(card.id)))) {
                        HomePoster(path: card.posterPath, name: card.name)
                            .matchedTransitionSource(id: HomeViewConstants.cardZoom(card.id), in: zoom)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(UpNextStatusLine.spoken(card))
                    }
                    .buttonStyle(.pressable)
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
        typeSize.isAccessibilitySize
            ? HomeViewConstants.largeTileMinimumWidth : Metrics.artwork(ShowsViewConstants.gridMinimumWidth, in: sizeClass)
    }
}

/// Home before its shows arrive: a grid of quiet tiles where they'll be, so the page doesn't jump when they land.
struct HomePlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            Text(verbatim: "Continue Watching")
                .textRole(.sectionTitle)
            TileGrid(minimumWidth: HomeViewConstants.tileMinimumWidth, spacing: Metrics.spacingMedium) {
                ForEach(0..<HomeViewConstants.placeholderTileCount, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                        RoundedRectangle(cornerRadius: HomeViewConstants.tileCornerRadius, style: .continuous)
                            .fill(Palette.quietFill)
                            .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
                        Text(verbatim: "Show Name")
                            .font(.subheadline.weight(.semibold))
                        Text(verbatim: "S1, E1 · Episode")
                            .font(.footnote)
                    }
                }
            }
            .placeholderBreathing()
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
                WatchingSections(sections: model.sections, zoom: zoom, actions: actions)
            }
        }
    }
    .task { await model.load() }
}
