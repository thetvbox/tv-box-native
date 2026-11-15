import SwiftUI
import TVBoxDesignSystem

/// Apple Intelligence's colors turning around a card's edge while it writes; still under Reduce Motion or in UI tests.
struct IntelligenceGlow: ViewModifier {
    let isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.backgroundMotion) private var backgroundMotion

    func body(content: Content) -> some View {
        content.overlay {
            if isActive {
                TimelineView(.animation(paused: reduceMotion || !backgroundMotion)) { context in
                    let turn = context.date.timeIntervalSinceReferenceDate / CatchUpConstants.turnSeconds
                    let angle = Angle.degrees(turn.truncatingRemainder(dividingBy: 1) * CatchUpConstants.fullTurn)
                    let shape = RoundedRectangle(cornerRadius: CatchUpConstants.cornerRadius, style: .continuous)
                    let ring = AngularGradient(colors: CatchUpConstants.glow, center: .center, angle: angle)
                    ZStack {
                        shape.strokeBorder(ring, lineWidth: CatchUpConstants.glowWidth)
                            .blur(radius: CatchUpConstants.glowBlur)
                        shape.strokeBorder(ring, lineWidth: CatchUpConstants.glowWidth)
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .transition(.opacity)
            }
        }
    }
}

extension View {
    func intelligenceGlow(_ isActive: Bool) -> some View {
        modifier(IntelligenceGlow(isActive: isActive))
    }
}

#Preview {
    Text(verbatim: "Writing…")
        .padding(48)
        .intelligenceGlow(true)
}
