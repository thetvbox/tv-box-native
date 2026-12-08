import SwiftUI

extension VerticalAlignment {
    /// The bottom edge of a card's poster, above its title, for lining things up beside the artwork whatever the title's length.
    nonisolated static let posterBottom = VerticalAlignment(PosterBottom.self)

    private nonisolated enum PosterBottom: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat {
            context[.bottom]
        }
    }
}
