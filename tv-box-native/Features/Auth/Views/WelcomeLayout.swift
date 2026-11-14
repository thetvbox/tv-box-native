import SwiftUI
import TVBoxDesignSystem

/// The welcome screens over the drifting background: the hero centered above actions resting at the bottom, scrolling at large sizes.
struct WelcomeLayout<Hero: View, Actions: View>: View {
    @ViewBuilder let hero: Hero
    @ViewBuilder let actions: Actions
    @State private var height: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingLarge) {
                Spacer(minLength: Metrics.spacingScreenTop)
                hero
                    .padding(.horizontal, Metrics.spacingLarge)
                Spacer(minLength: Metrics.spacingLarge)
                // One glass container renders the buttons together; spaced wider than its merge distance, each stays its own shape.
                GlassEffectContainer(spacing: Metrics.spacingXSmall) {
                    VStack(spacing: Metrics.spacingMedium) { actions }
                }
                    .frame(maxWidth: Metrics.formMaxWidth)
                    .padding(.horizontal, Metrics.spacingLarge)
                    .padding(.bottom, Metrics.spacingSmall)
            }
            .frame(maxWidth: .infinity, minHeight: height)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollEdgeEffectHidden(true, for: .bottom)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .background {
            ZStack {
                Color(uiColor: .systemBackground).ignoresSafeArea()
                WelcomeBackground()
            }
        }
    }
}

#Preview {
    WelcomeLayout {
        AuthHero()
    } actions: {
        GlassActionButton(title: "Continue", style: .prominent) {}
    }
}
