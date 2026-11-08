import SwiftUI
import TVBoxDesignSystem

/// Hides the app's content in the app switcher while the app lock is on.
struct PrivacyCoverView: View {
    var body: some View {
        Rectangle()
            .fill(.ultraThickMaterial)
            .ignoresSafeArea()
            .overlay {
                Image(AuthViewConstants.appMarkImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: AuthViewConstants.appMarkSize, height: AuthViewConstants.appMarkSize)
                    .clipShape(.rect(cornerRadius: AuthViewConstants.appMarkCornerRadius, style: .continuous))
            }
            .accessibilityHidden(true)
            .accessibilityAddTraits(.isModal)
    }
}

extension View {
    /// Covers this view, and hides it from VoiceOver, while the app is in the app switcher with the lock on.
    func privacyCovered(_ covered: Bool) -> some View {
        accessibilityHidden(covered)
            .overlay {
                if covered {
                    PrivacyCoverView()
                }
            }
    }
}

#Preview {
    PrivacyCoverView()
}
