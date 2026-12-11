import SwiftUI
import TVBoxDesignSystem

/// The last page: the year's card tilting into view, a button to share it, and a way back to the start.
struct RecapSharingPage: View {
    let year: Int
    let card: Image?
    let played: Bool
    let startOver: () -> Void

    var body: some View {
        VStack(spacing: Metrics.spacingLarge) {
            Text("That Was Your \(year, format: .number.grouping(.never))")
                .font(.largeTitle.weight(.bold))
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .recapReveal(played)
            if let card {
                card
                    .resizable()
                    .scaledToFit()
                    .frame(width: RecapViewConstants.sharePreviewWidth)
                    .clipShape(.rect(cornerRadius: Metrics.controlCornerRadius, style: .continuous))
                    .shadow(color: .black.opacity(RecapViewConstants.shareShadowOpacity), radius: RecapViewConstants.shareShadowRadius)
                    .rotation3DEffect(.degrees(played ? 0 : RecapViewConstants.sharePreviewTilt), axis: (x: 1, y: 0, z: 0))
                    .recapReveal(played, order: RecapViewConstants.Beat.hero)
                    .accessibilityHidden(true)
                RecapShareLink(card: card, year: year) {
                    Label("Share Your Year", systemImage: RecapViewConstants.Symbol.share)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                // A solid fill rather than glass: the accessibility audit judges glass by the system's appearance, not this page's dark.
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(Palette.prominentFill)
                .controlSize(.extraLarge)
                .accessibilityIdentifier(AccessibilityID.Recap.shareYear)
            }
            Button(action: startOver) {
                Label("Start Over", systemImage: RecapViewConstants.Symbol.startOver)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(RecapViewConstants.secondaryInk)
                    .frame(minHeight: Metrics.minimumTapTarget)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .accessibilityIdentifier(AccessibilityID.Recap.startOver)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    RecapSharingPage(year: 2026, card: AppMark.image, played: true) {}
        .padding()
}
