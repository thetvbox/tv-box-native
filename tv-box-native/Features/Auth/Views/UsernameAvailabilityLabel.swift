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
                .foregroundStyle(.secondary)
        case .invalid:
            Text("Use 3–20 letters, numbers, or underscores.")
                .font(.footnote)
                .foregroundStyle(.red)
        case .checking:
            Text("Checking…")
                .font(.footnote)
                .foregroundStyle(.secondary)
        case .available:
            Label("Available", systemImage: AppSymbols.available)
                .font(.footnote)
                .foregroundStyle(.green)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.usernameAvailable)
        case .taken:
            Label("Already taken", systemImage: AppSymbols.unavailable)
                .font(.footnote)
                .foregroundStyle(.red)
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
