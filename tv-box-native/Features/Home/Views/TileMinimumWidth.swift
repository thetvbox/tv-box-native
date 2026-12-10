import SwiftUI
import TVBoxDesignSystem

/// The narrowest a grid tile gets: bigger on a wide screen, and one across at the largest text sizes so names still fit.
@propertyWrapper
struct TileMinimumWidth: DynamicProperty {
    private let base: CGFloat
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var sizeClass

    // periphery:ignore - Swift calls it for `@TileMinimumWidth(120) var width`, which the scan doesn't see
    init(_ base: CGFloat) {
        self.base = base
    }

    var wrappedValue: CGFloat {
        typeSize.isAccessibilitySize ? HomeViewConstants.largeTileMinimumWidth : Metrics.artwork(base, in: sizeClass)
    }
}
