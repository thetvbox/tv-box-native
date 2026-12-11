import SwiftUI

/// A length that grows with the text size like `@ScaledMetric`, and by half again on a wide screen, for artwork sizes.
@propertyWrapper
public struct WideScaledMetric: DynamicProperty {
    @ScaledMetric private var scaled: CGFloat
    @Environment(\.horizontalSizeClass) private var sizeClass

    // periphery:ignore - Swift calls it for `@WideScaledMetric(relativeTo:) var width = 120`, which the scan doesn't see
    public init(wrappedValue: CGFloat, relativeTo style: Font.TextStyle = .body) {
        _scaled = ScaledMetric(wrappedValue: wrappedValue, relativeTo: style)
    }

    public var wrappedValue: CGFloat {
        Metrics.artwork(scaled, in: sizeClass)
    }
}
