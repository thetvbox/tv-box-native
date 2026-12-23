import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// Reading what was brought: the picture itself, or a card, with a glowing edge while it works, and each show's poster as it's found.
struct ImportReadingView: View {
    let found: [ShowRef]
    let pictures: [Data]
    let isIntelligent: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingLarge) {
                if let picture = pictures.first {
                    ScannedPicture(data: picture, others: pictures.count - 1)
                        .padding(.top, Metrics.spacingMedium)
                    status
                } else {
                    status
                        .padding(Metrics.spacingLarge)
                        .adaptiveGlass(in: .rect(cornerRadius: Metrics.cardCornerRadius))
                        .overlay { ReadingGlow(cornerRadius: Metrics.cardCornerRadius) }
                }
                posters
            }
            .padding(Metrics.spacingLarge)
            .frame(maxWidth: Metrics.formMaxWidth)
            .frame(maxWidth: .infinity)
            .motionSensitiveAnimation(.snappy, value: found.count)
        }
    }

    private var status: some View {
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
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityID.ImportHistory.progress)
    }

    private var posters: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: ImportViewConstants.foundPosterWidth), spacing: Metrics.spacingSmall)],
                  spacing: Metrics.spacingSmall) {
            ForEach(found, id: \.id) { show in
                PosterImage(path: show.posterPath, size: .w154, compact: true)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityLabel(Text(verbatim: show.name))
            }
        }
    }
}

/// The member's picture with a band of light passing over it, and how many more are behind it.
private struct ScannedPicture: View {
    let data: Data
    let others: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        BroughtPicture(data: data)
            .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
            .overlay { if !reduceMotion { light } }
            .clipShape(.rect(cornerRadius: ShowsViewConstants.posterCornerRadius, style: .continuous))
            .overlay { ReadingGlow(cornerRadius: ShowsViewConstants.posterCornerRadius) }
            .overlay(alignment: .bottomTrailing) {
                if others > 0 {
                    Text("+\(others)")
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, Metrics.spacingSmall)
                        .padding(.vertical, Metrics.spacingTiny)
                        .adaptiveGlass(in: .capsule)
                        .padding(Metrics.spacingXSmall)
                }
            }
            .showcasePosterSize()
            .accessibilityHidden(true)
    }

    private var light: some View {
        GeometryReader { proxy in
            let band = proxy.size.height * ImportViewConstants.Glow.bandShare
            let colors: [Color] = [.clear, .white.opacity(ImportViewConstants.Glow.bandOpacity), .clear]
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
                .frame(height: band)
                .phaseAnimator([-band, proxy.size.height]) { light, offset in
                    light.offset(y: offset)
                } animation: { _ in
                    .easeInOut(duration: ImportViewConstants.Glow.passSeconds)
                }
        }
        .blendMode(.plusLighter)
    }
}

/// A rainbow edge like the one Apple Intelligence draws while it works, turning slowly; it holds still for Reduce Motion.
struct ReadingGlow: View {
    let cornerRadius: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: ImportViewConstants.Glow.turnSeconds)
            let angle = Angle.degrees(turn / ImportViewConstants.Glow.turnSeconds * ImportViewConstants.Glow.fullTurn)
            let edge = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(AngularGradient(colors: ImportViewConstants.Glow.colors, center: .center, angle: angle),
                              lineWidth: ImportViewConstants.Glow.lineWidth)
            edge.overlay { edge.blur(radius: ImportViewConstants.Glow.blur) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    ImportReadingView(found: [ShowRef(id: 1, name: "Severance", posterPath: nil)], pictures: [], isIntelligent: true)
}
