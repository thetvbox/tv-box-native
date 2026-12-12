import SwiftUI
import TVBoxDesignSystem

/// Profile's way into Year in Review: a card like the stats beside it with a soft wash of blue, zooming open into the full review.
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
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(.primary)
            .padding(Metrics.spacingMedium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                wash
                    .clipShape(.rect(cornerRadius: RecapViewConstants.entryCornerRadius, style: .continuous))
            }
            .contentShape(.rect(cornerRadius: RecapViewConstants.entryCornerRadius, style: .continuous))
        }
        .buttonStyle(.pressable)
        .matchedTransitionSource(id: RecapViewConstants.transitionID, in: zoom)
        .accessibilityIdentifier(AccessibilityID.Recap.open)
    }

    /// The card's own fill with the accent fading in from the top corner, so it stands out without a rainbow.
    private var wash: some View {
        Palette.card
            .overlay {
                LinearGradient(
                    colors: [Palette.accent.opacity(RecapViewConstants.entryWashOpacity), .clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
    }

    private var eyebrow: Text {
        Text("\(Image(systemName: RecapViewConstants.Symbol.open)) Year in Review")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.accent)
    }

    private var title: Text {
        Text("Your \(year, format: .number.grouping(.never)) in TV").font(.title2.weight(.bold))
    }

    private var subtitle: Text {
        Text("What you watched, finished, and loved.").font(.subheadline).foregroundStyle(Palette.secondaryText)
    }
}

#Preview {
    @Previewable @Namespace var zoom
    RecapEntryCard(year: 2026, zoom: zoom) {}
        .padding()
}
