import SwiftUI

public extension View {
    /// Slides a shelf's card in from the trailing side a beat after the card before it, and just fades it when it goes.
    func shelfEntrance(at index: Int) -> some View {
        modifier(ShelfEntranceModifier(index: index))
    }

    /// Breathes softly while content is on its way, like the App Store's placeholders; still under Reduce Motion or `backgroundMotion` off.
    func placeholderBreathing() -> some View {
        modifier(PlaceholderBreathing())
    }
}

private struct ShelfEntranceModifier: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.transition(reduceMotion ? .opacity : transition)
    }

    /// Only offset, scale, and opacity change, so the slide is drawn without laying the shelf out again.
    private var transition: AnyTransition {
        let delay = min(Double(index) * Motion.stagger, Motion.maximumDelay)
        return .asymmetric(
            insertion: AnyTransition(SlideIn()).animation(Motion.entrance.delay(delay)),
            removal: .opacity.animation(.easeOut(duration: Motion.exitDuration))
        )
    }
}

/// A card a little small, faded, and pushed toward the trailing edge before it arrives; SwiftUI mirrors the push for right-to-left.
private struct SlideIn: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .offset(x: phase == .willAppear ? Motion.entranceDistance : 0)
            .scaleEffect(phase.isIdentity ? 1 : Motion.entranceScale)
            .opacity(phase.isIdentity ? 1 : 0)
    }
}

private struct PlaceholderBreathing: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.backgroundMotion) private var backgroundMotion

    /// Still placeholders run no animator at all, since one that cycles a single phase still keeps iOS 26 busy redrawing.
    @ViewBuilder
    func body(content: Content) -> some View {
        if reduceMotion || !backgroundMotion {
            content
        } else {
            content.phaseAnimator([1, Motion.placeholderFaint]) { view, opacity in
                view.opacity(opacity)
            } animation: { _ in
                .easeInOut(duration: Motion.placeholderBreath)
            }
        }
    }
}

#Preview {
    @Previewable @State var count = 0
    VStack(spacing: Metrics.spacingLarge) {
        Shelf {
            ForEach(0..<count, id: \.self) { index in
                Palette.quietFill
                    .frame(width: PreviewCard.width, height: PreviewCard.height)
                    .clipShape(.rect(cornerRadius: Metrics.cardCornerRadius))
                    .shelfEntrance(at: index)
            }
        }
        .frame(height: PreviewCard.height)
        .animation(Motion.entrance, value: count)
        Button(String("Fill")) { count = count == 0 ? PreviewCard.count : 0 }
        Palette.quietFill
            .frame(width: PreviewCard.width, height: Metrics.chipHeight)
            .placeholderBreathing()
    }
}

// periphery:ignore - the preview's stand-in cards; the scan leaves previews out
private enum PreviewCard {
    static let width: CGFloat = 100
    static let height: CGFloat = 150
    static let count = 8
}
