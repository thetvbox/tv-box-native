import SwiftUI
import TVBoxDesignSystem

/// A quiet note in a card where its rows would be, for a part of a page with nothing in it yet.
struct CardPlaceholder: View {
    let title: LocalizedStringKey
    let message: Text

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(title)
                .textRole(.rowTitle)
            message
                .textRole(.rowDetail)
                .foregroundStyle(Palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Metrics.spacingMedium)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// The rounded card each part of Activity and a profile sits on, over the grouped background.
    func cardBackground() -> some View {
        background(Palette.card, in: .rect(cornerRadius: Metrics.pageCardCornerRadius, style: .continuous))
    }
}

#Preview {
    CardPlaceholder(title: "Nothing Logged Yet", message: Text(verbatim: "Your days show up here."))
        .cardBackground()
        .padding()
}
