import SwiftUI

/// Lays views out left to right, wrapping onto a new line when the next one wouldn't fit, like tags.
public struct FlowLayout: Layout {
    private let spacing: CGFloat
    private let lineSpacing: CGFloat

    /// The lines sit as far apart as the views on them unless told otherwise, as for chips whose tap area already keeps lines apart.
    public init(spacing: CGFloat, lineSpacing: CGFloat? = nil) {
        self.spacing = spacing
        self.lineSpacing = lineSpacing ?? spacing
    }

    /// Each subview's natural size, measured once per layout pass rather than for every line break and placement.
    public func makeCache(subviews: Subviews) -> [CGSize] {
        subviews.map { $0.sizeThatFits(.unspecified) }
    }

    public func updateCache(_ cache: inout [CGSize], subviews: Subviews) {
        cache = makeCache(subviews: subviews)
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout [CGSize]) -> CGSize {
        let rows = rows(for: subviews, width: proposal.width ?? .infinity, natural: cache)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + lineSpacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout [CGSize]) {
        var top = bounds.minY
        for row in rows(for: subviews, width: bounds.width, natural: cache) {
            var leading = bounds.minX
            for (index, size) in zip(row.indices, row.sizes) {
                subviews[index].place(at: CGPoint(x: leading, y: top), proposal: ProposedViewSize(size))
                leading += size.width + spacing
            }
            top += row.height + lineSpacing
        }
    }

    /// Groups the subviews into lines no wider than `width`, wrapping the text of any one too wide for a line by itself.
    private func rows(for subviews: Subviews, width: CGFloat, natural: [CGSize]) -> [FlowRow] {
        var rows: [FlowRow] = []
        var current = FlowRow()
        for index in subviews.indices {
            let fitted = ProposedViewSize(width: width, height: nil)
            let size = natural[index].width > width ? subviews[index].sizeThatFits(fitted) : natural[index]
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width, !current.indices.isEmpty {
                rows.append(current)
                current = FlowRow()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
            current.sizes.append(size)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

/// One line of a flow layout: which subviews it holds and how much room they take.
private struct FlowRow {
    var indices: [Int] = []
    var sizes: [CGSize] = []
    var width: CGFloat = 0
    var height: CGFloat = 0
}

#Preview {
    FlowLayout(spacing: Metrics.spacingXSmall) {
        ForEach(["Drama", "Sci-Fi & Fantasy", "Mystery", "Thriller", "Workplace Comedy"], id: \.self) { tag in
            Text(verbatim: tag)
                .padding(.horizontal, Metrics.spacingSmall)
                .padding(.vertical, Metrics.spacingTiny)
                .background(.quaternary, in: .capsule)
        }
    }
    .frame(width: Metrics.formMaxWidth / 2)
}
