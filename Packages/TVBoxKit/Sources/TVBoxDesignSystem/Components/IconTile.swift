import SwiftUI

/// A white symbol on a small rounded square of colour, as beside each row in Settings; it grows with the text.
public struct IconTile: View {
    private let symbol: String
    private let tint: Color
    @ScaledMetric(relativeTo: .body) private var size = Metrics.iconTileSize

    public init(symbol: String, tint: Color) {
        self.symbol = symbol
        self.tint = tint
    }

    public var body: some View {
        Image(systemName: symbol)
            .font(.system(size: side * Metrics.iconTileSymbolShare, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: side, height: side)
            .background(tint.gradient, in: .rect(cornerRadius: side * Metrics.iconTileCornerShare, style: .continuous))
            .accessibilityHidden(true)
    }

    /// The tile stops growing before it would crowd out the row's words.
    private var side: CGFloat { min(size, Metrics.iconTileLargest) }
}

#Preview {
    HStack {
        IconTile(symbol: "bell.badge.fill", tint: .red)
        IconTile(symbol: "eye.slash.fill", tint: .indigo)
    }
}
