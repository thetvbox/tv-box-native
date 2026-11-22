import SwiftUI

/// Lays views out left to right, wrapping onto a new line when the next one wouldn't fit, like tags.
public struct FlowLayout: Layout {
    private let spacing: CGFloat

    public init(spacing: CGFloat) {
        self.spacing = spacing
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(for: subviews, width: proposal.width ?? .infinity)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var top = bounds.minY
        for row in rows(for: subviews, width: bounds.width) {
            var leading = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: leading, y: top), proposal: ProposedViewSize(size))
                leading += size.width + spacing
            }
            top += row.height + spacing
        }
    }

    /// Groups the subviews into lines no wider than `width`.
    private func rows(for subviews: Subviews, width: CGFloat) -> [FlowRow] {
        var rows: [FlowRow] = []
        var current = FlowRow()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width, !current.indices.isEmpty {
                rows.append(current)
                current = FlowRow()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

/// One line of a flow layout: which subviews it holds and how much room they take.
private struct FlowRow {
    var indices: [Int] = []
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
