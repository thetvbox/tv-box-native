import SwiftUI

/// Centers a scrolling page's rows within a comfortable reading width on a wide screen, leaving narrow screens as they are.
private struct ReadableContentWidth: ViewModifier {
    let width: CGFloat
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var available: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { available = $0 }
    }

    /// Nil keeps the system's own margins.
    private var margin: CGFloat? {
        guard sizeClass == .regular, available > width else { return nil }
        return (available - width) / Metrics.sides
    }
}

public extension View {
    /// Keeps a list, form, or scroll view's content to a readable width on iPad and the open iPhone Duo.
    func readableContentWidth(_ width: CGFloat = Metrics.readableWidth) -> some View {
        modifier(ReadableContentWidth(width: width))
    }
}

#Preview {
    List(1..<20) { row in
        Text(verbatim: "Row \(row)")
    }
    .readableContentWidth()
}
