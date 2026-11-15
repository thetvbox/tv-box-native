import SwiftUI

/// Shows a picker as segments, or as a menu at accessibility text sizes where segments would truncate.
private struct AdaptivePickerStyle: ViewModifier {
    let hugsSegments: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        if typeSize.isAccessibilitySize {
            content.pickerStyle(.menu)
        } else {
            content.pickerStyle(.segmented).fixedSize(horizontal: hugsSegments, vertical: hugsSegments)
        }
    }
}

public extension View {
    /// Segments at regular sizes, hugging their labels when `hugsSegments` is true, and a menu at accessibility sizes.
    func adaptivePickerStyle(hugsSegments: Bool = false) -> some View {
        modifier(AdaptivePickerStyle(hugsSegments: hugsSegments))
    }
}
