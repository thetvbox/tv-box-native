import SwiftUI

/// A rating as a star and its number, read by VoiceOver as "4.5 stars".
struct StarsLabel: View {
    let rating: Double

    var body: some View {
        Label { Text(rating, format: .number) } icon: { Image(systemName: ShowsViewConstants.Symbol.star) }
            .labelStyle(.titleAndIcon)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(.stars(rating))
    }
}

extension Text {
    /// "1 star" or "4.5 stars", for VoiceOver.
    static func stars(_ rating: Double) -> Text {
        rating == 1 ? Text("1 star") : Text("\(rating, format: .number) stars")
    }
}

#Preview {
    StarsLabel(rating: 4.5)
}
