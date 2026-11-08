import SwiftUI
import TVBoxDesignSystem

/// What's New the way Apple's apps show it: a large title, each feature with its symbol, and Continue at the bottom.
struct WhatsNewView: View {
    /// Shown as a sheet after an update when set; pushed from Settings without it.
    var onContinue: (() -> Void)?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
                Text("What's New in TV Box")
                    .font(.largeTitle.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .padding(.top, Metrics.spacingScreenTop)
                    .accessibilityAddTraits(.isHeader)
                ForEach(WhatsNewNotes.features) { feature in
                    FeatureRow(feature: feature)
                }
            }
            .padding(.horizontal, Metrics.spacingLarge)
            .padding(.bottom, Metrics.spacingLarge)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            if let onContinue {
                GlassEffectContainer {
                    GlassActionButton(title: "Continue", style: .prominent, action: onContinue)
                        .accessibilityIdentifier(AccessibilityID.Settings.whatsNewContinue)
                }
                .padding(.horizontal, Metrics.spacingLarge)
                .padding(.bottom, Metrics.spacingMedium)
            }
        }
        .navigationTitle(onContinue == nil ? Text("What's New") : Text(verbatim: ""))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One feature: its symbol in the accent color beside a title and a sentence.
private struct FeatureRow: View {
    let feature: WhatsNewFeature
    @ScaledMetric(relativeTo: .title) private var symbolWidth = SettingsViewConstants.featureSymbolWidth

    var body: some View {
        HStack(alignment: .top, spacing: Metrics.spacingMedium) {
            Image(systemName: feature.symbol)
                .font(.title)
                .foregroundStyle(Palette.accent)
                .frame(width: symbolWidth)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(feature.title)
                    .font(.headline)
                Text(feature.detail)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    WhatsNewView {}
}
