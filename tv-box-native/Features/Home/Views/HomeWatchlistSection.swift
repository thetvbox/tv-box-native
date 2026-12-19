import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The shows saved for later as one row of posters; the title opens the whole watchlist, a long press removes one.
struct HomeWatchlistSection: View {
    let items: [WatchlistItem]
    let zoom: Namespace.ID
    let onRemove: (Int) -> Void

    /// Widens with the text size, so the title under each poster wraps by words.
    @WideScaledMetric(relativeTo: .footnote) private var posterWidth = HomeViewConstants.shelfPosterWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Watchlist", seeAll: .watchlist, seeAllIdentifier: AccessibilityID.Home.watchlistSeeAll)
            Shelf {
                ForEach(items) { item in
                    let route = ShowRoute(item).zooming(from: HomeViewConstants.watchlistZoom(item.showID))
                    NavigationLink(value: PeopleRoute.show(route)) {
                        HomePoster(id: item.showID, path: item.showPosterPath, name: item.showName)
                            .frame(width: posterWidth)
                            .matchedTransitionSource(id: HomeViewConstants.watchlistZoom(item.showID), in: zoom)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityIdentifier(AccessibilityID.Home.watchlistShow(item.showID))
                    .contextMenu {
                        Button("Remove from Watchlist", systemImage: HomeViewConstants.Symbol.removeFromWatchlist, role: .destructive) {
                            onRemove(item.showID)
                        }
                    }
                }
            }
            .motionSensitiveAnimation(.snappy, value: items.map(\.showID))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.watchlist)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    NavigationStack {
        HomeWatchlistSection(items: model.watchlist, zoom: zoom) { _ in }
    }
    .task { await model.load() }
}
