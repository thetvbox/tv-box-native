import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Username with live availability and the invite code, then account creation.
struct CreateAccountView: View {
    @Bindable var model: AccountSetupModel
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            Text("Choose a username")
                .font(.title3.bold())

            TextField("Username", text: $model.username)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .glassField()
                .accessibilityIdentifier(AccessibilityID.AccountSetup.usernameField)
                .task(id: model.username) { await model.checkAvailability() }

            UsernameAvailabilityLabel(availability: model.availability)

            TextField("Invite code", text: $model.inviteCode)
                .textContentType(.oneTimeCode)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .glassField()
                .accessibilityIdentifier(AccessibilityID.AccountSetup.inviteField)

            GlassActionButton(title: model.isBusy ? "Creating…" : "Create account", style: .prominent) {
                Task { await model.createAccount() }
            }
            .disabled(!model.canCreate)
            .accessibilityIdentifier(AccessibilityID.AccountSetup.createSubmit)

            SecondaryTextButton(title: "Back", action: onBack)
        }
    }
}

#Preview {
    CreateAccountView(model: AuthModel().makeAccountSetupModel(), onBack: {})
        .padding()
}
