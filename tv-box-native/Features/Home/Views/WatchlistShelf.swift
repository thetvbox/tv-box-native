import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// The shows saved for later as a row of posters; each opens its show, and a long press takes it off the list.
struct WatchlistShelf: View {
    let items: [WatchlistItem]
    let zoom: Namespace.ID
    let onRemove: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Watchlist")
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(items) { item in
                        NavigationLink(value: ShowRoute(item).zooming(from: HomeViewConstants.watchlistZoom(item.showID))) {
                            poster(item)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Remove from Watchlist", systemImage: HomeViewConstants.Symbol.removeFromWatchlist, role: .destructive) {
                                onRemove(item.showID)
                            }
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
            .motionSensitiveAnimation(.snappy, value: items.map(\.showID))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.watchlist)
        }
    }

    private func poster(_ item: WatchlistItem) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            PosterImage(path: item.showPosterPath)
                .matchedTransitionSource(id: HomeViewConstants.watchlistZoom(item.showID), in: zoom)
            Text(item.showName)
                .font(.footnote.weight(.semibold))
                .lineLimit(HomeViewConstants.nameLineLimit, reservesSpace: true)
        }
        .frame(width: HomeViewConstants.shelfPosterWidth)
        .accessibilityElement(children: .combine)
    }
}
