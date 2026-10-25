import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Email field plus a submit button, shared by sign-in and account linking.
struct EmailEntryForm: View {
    @Binding var email: String
    let submitTitle: LocalizedStringKey
    let isBusy: Bool
    var glassNamespace: Namespace.ID?
    let onSubmit: () -> Void

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            TextField("Email", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .glassField()
                .glassID(AuthViewConstants.GlassID.emailField, in: glassNamespace)
                .accessibilityIdentifier(AccessibilityID.Form.emailField)

            GlassActionButton(title: submitTitle, style: .prominent, action: onSubmit)
                .disabled(!AuthConstants.isValidEmail(email) || isBusy)
                .glassID(AuthViewConstants.GlassID.emailSubmit, in: glassNamespace)
                .accessibilityIdentifier(AccessibilityID.Form.emailSubmit)
        }
    }
}

#Preview {
    EmailEntryForm(email: .constant(""), submitTitle: "Continue", isBusy: false) {}
        .padding()
}
