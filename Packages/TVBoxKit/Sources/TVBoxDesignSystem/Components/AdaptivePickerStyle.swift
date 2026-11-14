import SwiftUI

/// Shows a picker as segments, or as a menu at accessibility text sizes where segments would truncate.
private struct AdaptivePickerStyle: ViewModifier {
    let fitsSegments: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        if typeSize.isAccessibilitySize {
            content.pickerStyle(.menu)
        } else if fitsSegments {
            content.pickerStyle(.segmented).fixedSize()
        } else {
            content.pickerStyle(.segmented)
        }
    }
}

public extension View {
    /// Pass `fitsSegments` to size the segments to their labels instead of the available width.
    func adaptivePickerStyle(fitsSegments: Bool = false) -> some View {
        modifier(AdaptivePickerStyle(fitsSegments: fitsSegments))
    }
}
