import SwiftUI
import TVBoxDesignSystem

/// Profile's way into Year in Review: the latest year in white on the review's own near-black, with its eyebrow in the app's
/// blue, zooming open into the full review.
struct RecapEntryCard: View {
    let year: Int
    let zoom: Namespace.ID
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: Metrics.spacingMedium) {
                // One text for the whole card, so VoiceOver reads exactly what shows.
                Text("\(eyebrow)\n\(title)\n\(subtitle)")
                    .lineSpacing(Metrics.spacingTiny)
                Spacer(minLength: 0)
                Image(systemName: RecapViewConstants.Symbol.forward)
                    .font(.headline)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(.white)
            .padding(Metrics.spacingMedium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: RecapViewConstants.entryCornerRadius, style: .continuous)
                    .fill(RecapViewConstants.ink)
                    .strokeBorder(.white.opacity(RecapViewConstants.entryEdgeOpacity), lineWidth: 1)
            }
            .environment(\.colorScheme, .dark)
            .contentShape(.rect(cornerRadius: RecapViewConstants.entryCornerRadius, style: .continuous))
        }
        .buttonStyle(.pressable)
        .matchedTransitionSource(id: RecapViewConstants.transitionID, in: zoom)
        .accessibilityIdentifier(AccessibilityID.Recap.open)
    }

    private var eyebrow: Text {
        Text("\(Image(systemName: RecapViewConstants.Symbol.open)) Year in Review")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(Palette.prominentFill)
    }

    private var title: Text {
        Text("Your \(year, format: .number.grouping(.never)) in TV").font(.title2.weight(.bold))
    }

    private var subtitle: Text {
        Text("What you watched, finished, and loved.").font(.subheadline)
    }
}

#Preview {
    @Previewable @Namespace var zoom
    RecapEntryCard(year: 2026, zoom: zoom) {}
        .padding()
}
