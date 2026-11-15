import SwiftUI
import TVBoxDesignSystem

/// Profile's way into Year in Review: the latest year on a drifting glow that zooms open into the full review.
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
            .foregroundStyle(.primary)
            .padding(Metrics.spacingMedium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                DriftingMesh(colors: MeshPalette.story(0))
                    .clipShape(.rect(cornerRadius: RecapViewConstants.entryCornerRadius, style: .continuous))
            }
            .contentShape(.rect(cornerRadius: RecapViewConstants.entryCornerRadius, style: .continuous))
        }
        .buttonStyle(PressableCardStyle())
        .matchedTransitionSource(id: RecapViewConstants.transitionID, in: zoom)
        .accessibilityIdentifier(AccessibilityID.Recap.open)
    }

    private var eyebrow: Text {
        Text("\(Image(systemName: RecapViewConstants.Symbol.open)) Year in Review").font(.subheadline.weight(.semibold))
    }

    private var title: Text {
        Text("Your \(year, format: .number.grouping(.never)) in TV").font(.title2.weight(.bold))
    }

    private var subtitle: Text {
        Text("What you watched, finished, and loved.").font(.subheadline)
    }
}

/// Settles the card slightly under a finger, as App Store cards do; Reduce Motion keeps it still.
private struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? RecapViewConstants.pressedScale : 1)
            .motionSensitiveAnimation(.snappy, value: configuration.isPressed)
    }
}

#Preview {
    @Previewable @Namespace var zoom
    RecapEntryCard(year: 2026, zoom: zoom) {}
        .padding()
}
