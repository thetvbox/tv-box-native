import SwiftUI
import TVBoxDesignSystem

/// Header for the auth screens: the app icon over the title and tagline, the way Apple's own welcome screens open.
struct AuthHero: View {
    var title: LocalizedStringKey = "TV Box"
    var tagline: LocalizedStringKey = "Track what you're watching, together."

    var body: some View {
        VStack(spacing: Metrics.spacingMedium) {
            Image(AuthViewConstants.appMarkImage)
                .resizable()
                .scaledToFit()
                .frame(width: AuthViewConstants.appMarkSize, height: AuthViewConstants.appMarkSize)
                .clipShape(.rect(cornerRadius: AuthViewConstants.appMarkCornerRadius, style: .continuous))
                .shadow(radius: AuthViewConstants.appMarkShadowRadius, y: AuthViewConstants.appMarkShadowOffset)
                .accessibilityHidden(true)

            VStack(spacing: Metrics.spacingTiny) {
                Text(title)
                    .font(.largeTitle.bold())
                Text(tagline)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
    }
}

#Preview {
    AuthHero()
        .padding()
}
