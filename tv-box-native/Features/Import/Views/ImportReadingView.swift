import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// Reading what was brought: a card with a glowing edge while it works, and each show's poster as TMDB finds it.
struct ImportReadingView: View {
    let found: [ShowRef]
    let isIntelligent: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingLarge) {
                VStack(spacing: Metrics.spacingSmall) {
                    ProgressView()
                        .controlSize(.large)
                    (isIntelligent ? Text("Reading with Apple Intelligence") : Text("Reading"))
                        .font(.headline)
                    (found.isEmpty ? Text("Looking for shows and episodes…") : Text("Found ^[\(found.count) show](inflect: true)"))
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                        .contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity)
                .padding(Metrics.spacingLarge)
                .adaptiveGlass(in: .rect(cornerRadius: Metrics.cardCornerRadius))
                .overlay { ReadingGlow() }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityID.ImportHistory.progress)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: ImportViewConstants.foundPosterWidth), spacing: Metrics.spacingSmall)],
                          spacing: Metrics.spacingSmall) {
                    ForEach(found, id: \.id) { show in
                        PosterImage(path: show.posterPath, size: .w154, compact: true)
                            .transition(.scale.combined(with: .opacity))
                            .accessibilityLabel(Text(verbatim: show.name))
                    }
                }
            }
            .padding(Metrics.spacingLarge)
            .frame(maxWidth: Metrics.formMaxWidth)
            .frame(maxWidth: .infinity)
            .motionSensitiveAnimation(.snappy, value: found.count)
        }
    }
}

/// A rainbow edge like the one Apple Intelligence draws while it works, turning slowly; it holds still for Reduce Motion.
private struct ReadingGlow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: ImportViewConstants.Glow.turnSeconds)
            let angle = Angle.degrees(turn / ImportViewConstants.Glow.turnSeconds * ImportViewConstants.Glow.fullTurn)
            let edge = RoundedRectangle(cornerRadius: Metrics.cardCornerRadius)
                .strokeBorder(AngularGradient(colors: ImportViewConstants.Glow.colors, center: .center, angle: angle),
                              lineWidth: ImportViewConstants.Glow.lineWidth)
            edge.overlay { edge.blur(radius: ImportViewConstants.Glow.blur) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    ImportReadingView(found: [ShowRef(id: 1, name: "Severance", posterPath: nil)], isIntelligent: true)
}
