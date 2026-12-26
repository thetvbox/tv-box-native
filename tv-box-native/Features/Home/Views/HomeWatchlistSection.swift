import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The shows saved for later as one row of posters; the title opens the whole watchlist, a long press starts one or takes it off.
struct HomeWatchlistSection: View {
    let model: HomeModel
    let items: [WatchlistItem]
    let zoom: Namespace.ID

    /// Widens with the text size, so the title under each poster wraps by words.
    @WideScaledMetric(relativeTo: .footnote) private var posterWidth = HomeViewConstants.shelfPosterWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Watchlist", seeAll: .watchlist, seeAllIdentifier: AccessibilityID.Home.watchlistSeeAll)
            Shelf {
                ForEach(items) { item in
                    let route = ShowRoute(item.show).zooming(from: HomeViewConstants.watchlistZoom(item.showID))
                    NavigationLink(value: PeopleRoute.show(route)) {
                        NamedPoster(show: item.show)
                            .frame(width: posterWidth)
                            .matchedTransitionSource(id: HomeViewConstants.watchlistZoom(item.showID), in: zoom)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityIdentifier(AccessibilityID.Home.watchlistShow(item.showID))
                    .contextMenu { menu(for: item.show) }
                }
            }
            .motionSensitiveAnimation(.snappy, value: items.map(\.showID))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.watchlist)
        }
    }

    @ViewBuilder private func menu(for show: ShowRef) -> some View {
        if model.canStart(show) {
            Button("Start Watching", systemImage: ShowsViewConstants.Symbol.start) { Task { await model.startWatching(show) } }
        }
        Button("Remove from Watchlist", systemImage: HomeViewConstants.Symbol.removeFromWatchlist, role: .destructive) {
            Task { await model.removeFromWatchlist(show) }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    NavigationStack {
        HomeWatchlistSection(model: model, items: model.watchlist, zoom: zoom)
    }
    .task { await model.load() }
}
