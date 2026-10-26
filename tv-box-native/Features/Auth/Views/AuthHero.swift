import SwiftUI
import TVBoxDesignSystem

/// Header for the auth screens: a badge with a pulsing glow.
struct AuthHero: View {
    var title: LocalizedStringKey = "TV Box"
    var tagline: LocalizedStringKey = "Track what you're watching, together."

    @State private var glowOpacity = AuthViewConstants.heroGlowMinOpacity
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Metrics.spacingMedium) {
            badge

            VStack(spacing: Metrics.spacingTiny) {
                Text(title)
                    .font(.title.bold())
                Text(tagline)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var badge: some View {
        Circle()
            .fill(.clear)
            .frame(width: AuthViewConstants.heroBadgeSize, height: AuthViewConstants.heroBadgeSize)
            .background {
                Circle()
                    .fill(Palette.prominentFill)
                    .shadow(color: Palette.prominentFill.opacity(glowOpacity), radius: AuthViewConstants.heroGlowRadius)
            }
            .overlay {
                Image(systemName: AppSymbols.appBadge)
                    .font(.system(size: AuthViewConstants.heroBadgeIconSize, weight: .semibold))
                    .foregroundStyle(.white)
                    .clipShape(Circle())
            }
            .onAppear {
                guard !reduceMotion else {
                    glowOpacity = AuthViewConstants.heroGlowMaxOpacity
                    return
                }
                withAnimation(.easeInOut(duration: AuthViewConstants.heroGlowAnimationDuration).repeatForever(autoreverses: true)) {
                    glowOpacity = AuthViewConstants.heroGlowMaxOpacity
                }
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    AuthHero()
        .padding()
}
