import SwiftUI

/// Chips on one line when they fit, wrapping onto more lines when they don't, so none ever sits half off screen.
public struct ChipRow<Content: View>: View {
    private let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        // Each chip's tap area already spaces the lines, until the largest text makes the chips taller than it.
        FlowLayout(spacing: Metrics.spacingXSmall, lineSpacing: typeSize.isAccessibilitySize ? Metrics.spacingXSmall : 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Metrics.spacingMedium)
    }
}

#Preview {
    ChipRow {
        ForEach(["Diary", "History", "Watchlist", "Dropped", "Lists"], id: \.self) { title in
            Button(title) {}
                .buttonStyle(.chip(isSelected: title == "Diary"))
        }
    }
}
