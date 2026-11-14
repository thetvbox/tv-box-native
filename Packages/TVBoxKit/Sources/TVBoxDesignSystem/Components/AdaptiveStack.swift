import SwiftUI

/// Lays content out in a row, switching to a column at accessibility text sizes so nothing truncates.
public struct AdaptiveStack<Content: View>: View {
    private let regular: AnyLayout
    private let accessible: AnyLayout
    private let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(
        regular: some Layout = HStackLayout(spacing: Metrics.spacingSmall),
        accessible: some Layout = VStackLayout(alignment: .leading, spacing: Metrics.spacingSmall),
        @ViewBuilder content: () -> Content
    ) {
        self.regular = AnyLayout(regular)
        self.accessible = AnyLayout(accessible)
        self.content = content()
    }

    public var body: some View {
        let layout = typeSize.isAccessibilitySize ? accessible : regular
        layout { content }
    }
}

#Preview {
    AdaptiveStack {
        Text(verbatim: "Severance")
        Text(verbatim: "Season 2")
    }
}
