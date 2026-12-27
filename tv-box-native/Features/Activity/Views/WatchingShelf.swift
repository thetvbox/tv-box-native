import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxDesignSystem

/// A sideways row of what friends are watching, its last card always part way off the edge so it's plain there's more.
struct WatchingShelf<Card: Identifiable, Tile: View>: View {
    let cards: [Card]
    @ViewBuilder let tile: (Card) -> Tile
    @State private var width = 0.0
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.pageMargin) private var margin

    var body: some View {
        Shelf(isLazy: false) {
            ForEach(cards) { card in
                tile(card).frame(width: cardWidth)
            }
        }
        .contentMargins(.vertical, Metrics.spacingXSmall, for: .scrollContent)
        .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
    }

    private var cardWidth: Double {
        PeekingRow.cardWidth(
            near: typeSize.isAccessibilitySize ? ActivityViewConstants.largeTileWidth : ActivityViewConstants.tileWidth,
            in: width - margin.leading, spacing: Metrics.spacingSmall
        )
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    NavigationStack {
        WatchingShelf(cards: model.watching) { friend in
            FriendWatchingTile(entry: friend.latest, caption: .friend(others: friend.others.count), model: model)
        }
    }
    .task { await model.load() }
}
