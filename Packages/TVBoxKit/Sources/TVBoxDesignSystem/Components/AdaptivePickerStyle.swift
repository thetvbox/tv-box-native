import SwiftUI

/// Shows a picker as segments, or as a menu at accessibility text sizes where segments would truncate.
private struct AdaptivePickerStyle: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        if typeSize.isAccessibilitySize {
            content.pickerStyle(.menu)
        } else {
            content.pickerStyle(.segmented)
        }
    }
}

public extension View {
    /// Segments at regular sizes and a menu at accessibility sizes.
    func adaptivePickerStyle() -> some View {
        modifier(AdaptivePickerStyle())
    }
}
