import SwiftUI
import TVBoxDesignSystem

/// A bold section title on Home, read by VoiceOver as a heading.
struct HomeSectionHeader: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.title2.weight(.bold))
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, Metrics.spacingMedium)
    }
}

#Preview {
    HomeSectionHeader("Coming Up")
}
