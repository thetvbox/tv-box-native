import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The first of the shows saved for later, in the same poster grid as Caught Up; the title opens the whole watchlist,
/// each poster opens its show, and a long press takes it off the list.
struct WatchlistSection: View {
    let items: [WatchlistItem]
    let zoom: Namespace.ID
    let onRemove: (Int) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Watchlist", seeAll: .watchlist, seeAllIdentifier: AccessibilityID.Home.watchlistSeeAll)
            TileGrid(minimumWidth: minimumWidth, spacing: Metrics.spacingSmall) {
                ForEach(items.prefix(HomeViewConstants.watchlistPreviewCount)) { item in
                    let route = ShowRoute(item).zooming(from: HomeViewConstants.watchlistZoom(item.showID))
                    NavigationLink(value: PeopleRoute.show(route)) {
                        HomePoster(path: item.showPosterPath, name: item.showName)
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
            .padding(.horizontal, Metrics.spacingMedium)
            .motionSensitiveAnimation(.snappy, value: items.map(\.showID))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.watchlist)
        }
    }

    private var minimumWidth: CGFloat {
        typeSize.isAccessibilitySize
            ? HomeViewConstants.largeTileMinimumWidth : Metrics.artwork(ShowsViewConstants.gridMinimumWidth, in: sizeClass)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    NavigationStack {
        WatchlistSection(items: model.watchlist, zoom: zoom) { _ in }
    }
    .task { await model.load() }
}
