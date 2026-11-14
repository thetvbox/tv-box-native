import SwiftUI

/// A rating as a star and its number, read by VoiceOver as "4.5 stars".
struct StarsLabel: View {
    let rating: Double

    var body: some View {
        Label { Text(rating, format: .number) } icon: { Image(systemName: ShowsViewConstants.Symbol.star) }
            .labelStyle(.titleAndIcon)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(rating, format: .number) stars"))
    }
}

#Preview {
    StarsLabel(rating: 4.5)
}
