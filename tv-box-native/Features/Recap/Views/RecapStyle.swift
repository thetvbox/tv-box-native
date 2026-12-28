import SwiftUI
import TVBoxDesignSystem

/// A page's heading as a small blue eyebrow over the headline figure, like the labels in Fitness, read as a header by VoiceOver.
struct RecapHeading: View {
    private let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.bold))
            .textCase(.uppercase)
            .tracking(RecapViewConstants.eyebrowTracking)
            .foregroundStyle(Palette.accent)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    /// Fades and grows into place once its page plays, `order` beats after the page's first piece.
    func recapReveal(_ played: Bool, order: Int = 0) -> some View {
        opacity(played ? 1 : 0)
            .scaleEffect(played ? 1 : RecapViewConstants.hiddenScale, anchor: .leading)
            .animation(RecapViewConstants.reveal.delay(Double(order) * RecapViewConstants.staggerSeconds), value: played)
    }

    /// Slides in from the trailing edge once its page plays, `order` beats after the page's first piece.
    func recapSlide(_ played: Bool, order: Int = 0) -> some View {
        opacity(played ? 1 : 0)
            .offset(x: played ? 0 : RecapViewConstants.slideDistance)
            .animation(RecapViewConstants.reveal.delay(Double(order) * RecapViewConstants.staggerSeconds), value: played)
    }
}

#Preview {
    VStack(alignment: .leading) {
        RecapHeading("Most Watched")
            .recapReveal(true)
        Text(verbatim: "Severance")
            .recapSlide(true, order: 1)
    }
}
