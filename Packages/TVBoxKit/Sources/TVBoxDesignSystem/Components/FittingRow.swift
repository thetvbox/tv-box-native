import SwiftUI

/// Buttons side by side, as equal as their words allow, or one above another at full width once they can't all fit on a line.
public struct FittingRow: Layout {
    private let spacing: CGFloat

    @MainActor public init(spacing: CGFloat = Metrics.spacingSmall) {
        self.spacing = spacing
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let natural = subviews.map { $0.sizeThatFits(.unspecified).width }
        let gaps = spacing * CGFloat(max(subviews.count - 1, 0))
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? natural.reduce(gaps, +)
        if let widths = shares(of: width, natural: natural) {
            return CGSize(width: width, height: heights(of: subviews, widths: widths).max() ?? 0)
        }
        let stacked = heights(of: subviews, widths: subviews.map { _ in width })
        return CGSize(width: width, height: stacked.reduce(gaps, +))
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let natural = subviews.map { $0.sizeThatFits(.unspecified).width }
        var corner = bounds.origin
        if let widths = shares(of: bounds.width, natural: natural) {
            for (subview, width) in zip(subviews, widths) {
                subview.place(at: corner, proposal: ProposedViewSize(width: width, height: bounds.height))
                corner.x += width + spacing
            }
            return
        }
        for (subview, height) in zip(subviews, heights(of: subviews, widths: subviews.map { _ in bounds.width })) {
            subview.place(at: corner, proposal: ProposedViewSize(width: bounds.width, height: height))
            corner.y += height + spacing
        }
    }

    /// Each one's width on a shared line: its natural width where that's more than an equal share, and the rest split evenly.
    private func shares(of width: CGFloat, natural: [CGFloat]) -> [CGFloat]? {
        let room = width - spacing * CGFloat(max(natural.count - 1, 0))
        guard natural.reduce(0, +) <= room + Self.rounding else { return nil }
        return shares(of: room, natural: natural, keeping: [])
    }

    /// Shares out what the `wide` ones leave, and again whenever that makes another one too wide for its share.
    private func shares(of room: CGFloat, natural: [CGFloat], keeping wide: Set<Int>) -> [CGFloat] {
        let left = room - wide.reduce(0) { $0 + natural[$1] }
        let share = left / CGFloat(max(natural.count - wide.count, 1))
        let wider = natural.indices.filter { !wide.contains($0) && natural[$0] > share }
        guard wider.isEmpty else { return shares(of: room, natural: natural, keeping: wide.union(wider)) }
        return natural.indices.map { wide.contains($0) ? natural[$0] : share }
    }

    private func heights(of subviews: Subviews, widths: [CGFloat]) -> [CGFloat] {
        zip(subviews, widths).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }
    }

    /// Forgives the fraction of a point that measuring and dividing lose, so a row that just fits doesn't stack.
    private static let rounding: CGFloat = 0.5
}

#Preview {
    VStack(spacing: Metrics.spacingLarge) {
        ForEach([Metrics.formMaxWidth, Metrics.formMaxWidth / 2], id: \.self) { width in
            FittingRow {
                GlassActionButton(title: "Mark Watched", systemImage: "checkmark.circle.fill", style: .prominent) {}
                GlassActionButton(title: "Other Day", systemImage: "calendar") {}
            }
            .frame(width: width)
        }
    }
    .padding()
}
