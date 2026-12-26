import SwiftUI

/// The chevron at the end of a row that leads somewhere, as in the Settings app.
public struct DisclosureChevron: View {
    public init() {}

    public var body: some View {
        Image(systemName: AppSymbols.disclosure)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.secondaryText)
            .accessibilityHidden(true)
    }
}

/// A card's row that opens something: a symbol, what it is over a line about it, and a chevron.
public struct LinkRowLabel: View {
    private let symbol: String
    private let title: Text
    private let detail: Text
    private let symbolWidth: CGFloat?

    /// `symbolWidth` lines the words up with rows that start with a poster.
    public init(symbol: String, title: Text, detail: Text, symbolWidth: CGFloat? = nil) {
        self.symbol = symbol
        self.title = title
        self.detail = detail
        self.symbolWidth = symbolWidth
    }

    public var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Palette.accent)
                .frame(minWidth: symbolWidth)
                .accessibilityHidden(true)
            // One text for both lines, so VoiceOver reads exactly what shows.
            Text("\(title.foregroundStyle(Color.primary))\n\(detail.foregroundStyle(Palette.secondaryText))", bundle: .module)
                .lineSpacing(Metrics.spacingTiny)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            DisclosureChevron()
        }
        .frame(minHeight: Metrics.minimumTapTarget)
        .contentShape(.rect)
    }
}

#Preview {
    LinkRowLabel(
        symbol: "sparkles", title: Text(verbatim: "Your 2026 in TV").font(.body.weight(.semibold)),
        detail: Text(verbatim: "Year in Review").font(.subheadline)
    )
    .padding()
}
