import SwiftUI
import TVBoxDesignSystem

/// The app icon rising in over the title and tagline, the way Apple's own welcome screens open.
struct AuthHero: View {
    var title: LocalizedStringKey = "TV Box"
    var tagline: LocalizedStringKey = "Track what you're watching, together."
    var titleIdentifier = ""
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Metrics.spacingMedium) {
            Image(AuthViewConstants.appMarkImage)
                .resizable()
                .scaledToFit()
                .frame(width: AuthViewConstants.appMarkSize, height: AuthViewConstants.appMarkSize)
                .clipShape(.rect(cornerRadius: AuthViewConstants.appMarkCornerRadius, style: .continuous))
                .shadow(radius: AuthViewConstants.appMarkShadowRadius, y: AuthViewConstants.appMarkShadowOffset)
                .scaleEffect(appeared ? 1 : AuthViewConstants.entranceScale)
                .accessibilityHidden(true)

            VStack(spacing: Metrics.spacingTiny) {
                Text(title)
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(titleIdentifier)
                Text(tagline)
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
