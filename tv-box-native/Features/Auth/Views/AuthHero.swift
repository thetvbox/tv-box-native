import SwiftUI
import TVBoxDesignSystem

/// The app icon rising in over the title and tagline, the way Apple's own welcome screens open.
struct AuthHero: View {
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Metrics.spacingMedium) {
            AppMark(size: AuthViewConstants.appMarkSize)
                .shadow(radius: AuthViewConstants.appMarkShadowRadius, y: AuthViewConstants.appMarkShadowOffset)
                .scaleEffect(appeared ? 1 : AuthViewConstants.entranceScale)

            VStack(spacing: Metrics.spacingTiny) {
                Text(verbatim: "TV Box")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Track what you're watching, together.")
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : AuthViewConstants.entranceOffset)
        }
        .onAppear {
            // Under Reduce Motion the hero is simply there, without the spring.
            let entrance = Animation.spring(duration: AuthViewConstants.entranceDuration, bounce: AuthViewConstants.entranceBounce)
            withAnimation(reduceMotion ? nil : entrance) { appeared = true }
        }
    }
}

#Preview {
    AuthHero()
        .padding()
}
