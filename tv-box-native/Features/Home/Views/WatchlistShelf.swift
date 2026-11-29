import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The shows saved for later as a row of posters; each opens its show, and a long press takes it off the list.
struct WatchlistShelf: View {
    let items: [WatchlistItem]
    let zoom: Namespace.ID
    let onRemove: (Int) -> Void

    /// Widens with the text size, so the title under each tile wraps by words.
    @ScaledMetric(relativeTo: .footnote) private var posterWidth = HomeViewConstants.shelfPosterWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader(
                "Watchlist",
                seeAll: .watchlist,
                seeAllIdentifier: AccessibilityID.Home.watchlistSeeAll
            )
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(items) { item in
                        let route = ShowRoute(item).zooming(from: HomeViewConstants.watchlistZoom(item.showID))
                        NavigationLink(value: PeopleRoute.show(route)) {
                            poster(item)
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
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: posterWidth)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    @Previewable @Namespace var zoom
    NavigationStack {
        WatchlistShelf(items: model.watchlist, zoom: zoom) { _ in }
    }
    .task { await model.load() }
}
