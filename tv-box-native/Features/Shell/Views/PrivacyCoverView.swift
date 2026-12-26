import SwiftUI
import TVBoxDesignSystem

/// Hides the app's content in the app switcher while the app lock is on.
struct PrivacyCoverView: View {
    var body: some View {
        Rectangle()
            .fill(.ultraThickMaterial)
            .ignoresSafeArea()
            .overlay {
                AppMark(size: AuthViewConstants.appMarkSize)
            }
            .accessibilityHidden(true)
            .accessibilityAddTraits(.isModal)
    }
}

#Preview {
    PrivacyCoverView()
}
