import SwiftUI

/// A small all-caps tag such as Up Next or New, white on the accent, sized to sit on the baseline of the text beside it.
public struct Badge: View {
    private let title: Text

    public init(_ title: Text) {
        self.title = title
    }

    public var body: some View {
        title
            .font(.caption.weight(.bold))
            .textCase(.uppercase)
            .foregroundStyle(Palette.prominentFillLabel)
            .padding(.horizontal, Metrics.badgeHorizontalPadding)
            .padding(.vertical, Metrics.badgeVerticalPadding)
            .background(Palette.prominentFill, in: .capsule)
    }
}

#Preview {
    HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingXSmall) {
        Text(verbatim: "Episode 1").textRole(.eyebrow)
        Badge(Text(verbatim: "Up Next"))
    }
    .padding()
}
