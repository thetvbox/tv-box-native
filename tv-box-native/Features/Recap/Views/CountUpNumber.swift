import SwiftUI

/// A big number that counts up from zero, with a soft tap, once its page plays; VoiceOver reads only the final number.
struct CountUpNumber: View {
    let value: Int
    let played: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var size = RecapViewConstants.heroSize

    var body: some View {
        CountingText(value: played ? Double(value) : 0)
            .font(.system(size: size, weight: .bold))
            .tracking(RecapViewConstants.figureTracking)
            .lineLimit(1)
            .minimumScaleFactor(RecapViewConstants.minimumTextScale)
            .animation(.easeOut(duration: RecapViewConstants.countSeconds), value: played)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: played) { _, now in now }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(value, format: .number))
    }
}

/// Draws whichever number an animation is passing through, so the count visibly climbs instead of jumping.
private struct CountingText: View, Animatable {
    var value: Double

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(Int(value.rounded()), format: .number)
            .monospacedDigit()
    }
}

#Preview {
    @Previewable @State var played = false
    CountUpNumber(value: 482, played: played)
        .onTapGesture { played.toggle() }
}
