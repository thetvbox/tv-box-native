import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Live feedback under the username field.
struct UsernameAvailabilityLabel: View {
    let availability: UsernameAvailability

    var body: some View {
        switch availability {
        case .idle:
            Text("3–20 letters, numbers, or underscores.")
                .font(.footnote)
                .foregroundStyle(Palette.secondaryText)
        case .invalid:
            Text("Use 3–20 letters, numbers, or underscores.")
                .font(.footnote)
                .foregroundStyle(Palette.error)
        case .checking:
            Text("Checking…")
                .font(.footnote)
                .foregroundStyle(Palette.secondaryText)
        case .available:
            Label("Available", systemImage: AppSymbols.available)
                .font(.footnote)
                .foregroundStyle(Palette.success)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.usernameAvailable)
        case .taken:
            Label("Already taken", systemImage: AppSymbols.unavailable)
                .font(.footnote)
                .foregroundStyle(Palette.error)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.usernameTaken)
        }
    }
}

#Preview {
    VStack {
        UsernameAvailabilityLabel(availability: .available)
        UsernameAvailabilityLabel(availability: .taken)
    }
}
