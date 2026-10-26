import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// One-time-code field that submits itself once complete, shared by sign-in and account linking.
struct CodeEntryForm: View {
    let email: String
    @Binding var code: String
    let isBusy: Bool
    var glassNamespace: Namespace.ID?
    let onComplete: () -> Void
    let onChangeEmail: () -> Void

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            Text("Enter the code sent to \(email)")
                .font(.footnote)
                .foregroundStyle(Palette.secondaryText)

            TextField("6-digit code", text: $code)
                .textContentType(.oneTimeCode)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.title3.monospacedDigit())
                .glassField()
                .glassID(AuthViewConstants.GlassID.codeField, in: glassNamespace)
                .disabled(isBusy)
                .accessibilityIdentifier(AccessibilityID.Form.codeField)
                .onChange(of: code) { _, newValue in
                    let sanitized = AuthConstants.sanitizedCode(newValue)
                    if sanitized != newValue { code = sanitized }
                    if sanitized.count == AuthConstants.otpLength { onComplete() }
                }

            SecondaryTextButton(title: "Use a different email", action: onChangeEmail)
                .accessibilityIdentifier(AccessibilityID.Form.changeEmail)
        }
    }
}

#Preview {
    CodeEntryForm(email: "a@b.co", code: .constant(""), isBusy: false, onComplete: {}, onChangeEmail: {})
        .padding()
}
