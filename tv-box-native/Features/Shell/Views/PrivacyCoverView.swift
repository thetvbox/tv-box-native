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

#Preview {
    PrivacyCoverView()
}
