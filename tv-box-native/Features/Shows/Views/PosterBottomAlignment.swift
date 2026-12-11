import SwiftUI

/// The bottom edge of a card's poster, above its title, for lining things up beside the artwork whatever the title's length.
nonisolated enum PosterBottom: AlignmentID {
    static func defaultValue(in context: ViewDimensions) -> CGFloat {
        context[.bottom]
    }
}

extension VerticalAlignment {
    nonisolated static let posterBottom = VerticalAlignment(PosterBottom.self)
}

extension View {
    /// Marks this view, a card's poster, as where the card's `posterBottom` lies, so the card's title can sit beneath it.
    func posterBottomGuide() -> some View {
        alignmentGuide(.posterBottom, computeValue: PosterBottom.defaultValue(in:))
    }
}
