import SwiftUI
import TVBoxDesignSystem

/// As many columns as fit (an even count past two), each row as tall as its tallest tile, so tiles side by side line up.
struct TileGrid: Layout {
    let minimumWidth: CGFloat
    let spacing: CGFloat
    /// The space between rows, where it differs from the space between columns.
    var rowSpacing: CGFloat?
    /// How many columns to use, where it's settled rather than whatever fits.
    var columns: Int?

    /// Row heights by the width they were measured for, so placing the tiles doesn't measure them all again.
    func makeCache(subviews: Subviews) -> [CGFloat: [CGFloat]] {
        [:]
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout [CGFloat: [CGFloat]]) -> CGSize {
        // Asked with no limit, as a side-by-side layout first asks, it sizes for one column rather than an endless row.
        let proposed = proposal.width ?? minimumWidth
        let width = proposed.isFinite ? proposed : minimumWidth
        let heights = rowHeights(subviews, width: width, cache: &cache)
        let total = heights.reduce(0, +) + (rowSpacing ?? spacing) * CGFloat(max(heights.count - 1, 0))
        return CGSize(width: width, height: total)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout [CGFloat: [CGFloat]]) {
        let columns = columnCount(in: bounds.width)
        let tileWidth = columnWidth(in: bounds.width, columns: columns)
        var top = bounds.minY
        for (row, height) in rowHeights(subviews, width: bounds.width, cache: &cache).enumerated() {
            for column in 0..<columns {
                let index = row * columns + column
                guard index < subviews.count else { break }
                let leading = bounds.minX + CGFloat(column) * (tileWidth + spacing)
                subviews[index].place(at: CGPoint(x: leading, y: top), proposal: ProposedViewSize(width: tileWidth, height: height))
            }
            top += height + (rowSpacing ?? spacing)
        }
    }

    private func columnCount(in width: CGFloat) -> Int {
        columns ?? GridColumns.count(fitting: width, minimum: minimumWidth, spacing: spacing)
    }

    private func columnWidth(in width: CGFloat, columns: Int) -> CGFloat {
        (width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
    }

    private func rowHeights(_ subviews: Subviews, width: CGFloat, cache: inout [CGFloat: [CGFloat]]) -> [CGFloat] {
        if let measured = cache[width] { return measured }
        let columns = columnCount(in: width)
        let tileWidth = columnWidth(in: width, columns: columns)
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: tileWidth, height: nil)).height }
        let rows = stride(from: 0, to: heights.count, by: columns).map { start in
            heights[start..<min(start + columns, heights.count)].max() ?? 0
        }
        cache[width] = rows
        return rows
    }
}

#Preview {
    TileGrid(minimumWidth: HomeViewConstants.tileMinimumWidth, spacing: Metrics.spacingSmall) {
        ForEach(0..<HomeViewConstants.placeholderTileCount, id: \.self) { index in
            RoundedRectangle(cornerRadius: HomeViewConstants.tileCornerRadius)
                .fill(Palette.prominentFill.gradient)
                .aspectRatio(HomeViewConstants.cardAspectRatio, contentMode: .fit)
                .padding(.bottom, CGFloat(index) * Metrics.spacingLarge)
        }
    }
    .padding()
}
