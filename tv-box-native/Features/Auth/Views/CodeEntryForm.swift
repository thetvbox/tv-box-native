import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// A form page for the emailed one-time code, which AutoFill can fill from Mail; it submits itself, once, when all six digits are in.
struct CodeEntryForm: View {
    let email: String
    @Binding var code: String
    let error: String?
    let isBusy: Bool
    let onComplete: () -> Void
    let onResend: () -> Void
    let onChangeEmail: () -> Void
    @FocusState private var focused: Bool

    /// The code last handed to `onComplete`, so cleaning a pasted code, which changes it twice, submits it once.
    @State private var submitted: String?

    var body: some View {
        Form {
            Section {
                TextField("6-digit code", text: $code)
                    .textContentType(.oneTimeCode)
                    .keyboardType(.numberPad)
                    .font(.title2.monospacedDigit().weight(.semibold))
                    .multilineTextAlignment(.center)
                    .focused($focused)
                    .disabled(isBusy)
                    .accessibilityIdentifier(AccessibilityID.Form.codeField)
                    .onChange(of: code) { _, newValue in
                        let sanitized = AuthConstants.sanitizedCode(newValue)
                        if sanitized != newValue { code = sanitized }
                        submitIfComplete(sanitized)
                    }
                    // Digits typed while the email sends go in once it's sent; a wrong code puts the cursor back.
                    .onChange(of: isBusy) { _, busy in
                        guard !busy else { return }
                        focused = true
                        submitIfComplete(AuthConstants.sanitizedCode(code))
                    }
            } footer: {
                FormFooter(text: "Enter the code we sent to \(email).", error: error)
            }
            Section {
                Button("Resend Code", action: onResend)
                    .disabled(isBusy)
                    .accessibilityIdentifier(AccessibilityID.Form.resendCode)
                Button("Use a Different Email", action: onChangeEmail)
                    .accessibilityIdentifier(AccessibilityID.Form.changeEmail)
            }
        }
        .toolbar {
            if isBusy {
                ToolbarItem(placement: .confirmationAction) { ProgressView() }
            }
        }
        .onAppear { focused = true }
    }

    /// Submits six clean digits the first time a change shows them, even when the field still shows the uncleaned text.
    private func submitIfComplete(_ digits: String) {
        guard digits.count == AuthConstants.otpLength else {
            submitted = nil
            return
        }
        guard digits != submitted, !isBusy else { return }
        submitted = digits
        onComplete()
    }
}

#Preview {
    NavigationStack {
        CodeEntryForm(email: "a@b.co", code: .constant(""), error: nil, isBusy: false, onComplete: {}, onResend: {}, onChangeEmail: {})
            .navigationTitle("Check Your Email")
    }
}
