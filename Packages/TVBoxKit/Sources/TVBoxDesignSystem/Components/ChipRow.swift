import SwiftUI

/// Chips on one line when they fit, wrapping onto more lines when they don't, so none ever sits half off screen.
public struct ChipRow<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        FlowLayout(spacing: Metrics.spacingXSmall) { content }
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
