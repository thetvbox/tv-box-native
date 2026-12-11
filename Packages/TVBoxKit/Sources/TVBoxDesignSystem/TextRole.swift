import SwiftUI

/// The kinds of text the app shows, so the same kind looks the same on every screen.
public enum TextRole: Sendable {
    /// A section's heading on a scrolling page, like the TV app's shelf titles.
    case sectionTitle
    /// A show's name on a card, tile, or hero.
    case cardTitle
    /// The main line of a row.
    case rowTitle
    /// The line under a row's title.
    case rowDetail
    /// Dates, counts, and other small facts.
    case meta
    /// A small all-caps label over a title, such as "Episode 3".
    case eyebrow
    /// The number in a stat tile.
    case statValue
    /// The words under a stat's number.
    case statLabel
    /// Running text, such as a synopsis.
    case body

    /// The role's font, for text that needs its own colour.
    public var font: Font {
        switch self {
        case .sectionTitle: .title3.weight(.bold)
        case .cardTitle: .headline
        case .rowTitle: .body.weight(.semibold)
        case .rowDetail: .subheadline
        case .meta: .footnote
        case .eyebrow: .caption.weight(.semibold)
        case .statValue: .system(.title2, design: .rounded, weight: .bold).monospacedDigit()
        case .statLabel: .footnote.weight(.medium)
        case .body: .body
        }
    }

    var isSecondary: Bool {
        switch self {
        case .rowDetail, .meta, .eyebrow, .statLabel: true
        case .sectionTitle, .cardTitle, .rowTitle, .statValue, .body: false
        }
    }
}

public extension View {
    /// Sets the font, colour, and case the role calls for.
    func textRole(_ role: TextRole) -> some View {
        font(role.font)
            .foregroundStyle(role.isSecondary ? Palette.secondaryText : Color.primary)
            .textCase(role == .eyebrow ? .uppercase : nil)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
        Text(verbatim: "Up Next").textRole(.sectionTitle)
        Text(verbatim: "Episode 3").textRole(.eyebrow)
        Text(verbatim: "Severance").textRole(.cardTitle)
        Text(verbatim: "Hello, Ms. Cobel").textRole(.rowTitle)
        Text(verbatim: "Season 2 · 6 left").textRole(.rowDetail)
        Text(verbatim: "Aired Jan 17").textRole(.meta)
        Text(verbatim: "244").textRole(.statValue)
        Text(verbatim: "Episodes").textRole(.statLabel)
    }
    .padding()
}
