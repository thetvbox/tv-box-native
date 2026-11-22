import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// A form page asking for an email, sent with Next in the toolbar or the keyboard's Continue key; used to sign in and to link.
struct EmailEntryForm: View {
    @Binding var email: String
    let footer: LocalizedStringKey
    let error: String?
    let isBusy: Bool
    let onSubmit: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        Form {
            Section {
                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.continue)
                    .focused($focused)
                    .onSubmit(submit)
                    .accessibilityIdentifier(AccessibilityID.Form.emailField)
            } footer: {
                FormFooter(text: footer, error: error ?? hint)
            }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                if isBusy {
                    ProgressView()
                } else {
                    Button("Next", action: submit)
                        .disabled(!canSubmit)
                        .accessibilityIdentifier(AccessibilityID.Form.emailSubmit)
                }
            }
        }
        .onAppear { focused = true }
    }

    private var canSubmit: Bool {
        AuthConstants.isValidEmail(email) && !isBusy
    }

    /// Why Next is greyed out, once the member has typed an address and moved on from it.
    private var hint: String? {
        guard !focused, !email.isEmpty, !AuthConstants.isValidEmail(email) else { return nil }
        return String(localized: "Enter an email address like name@example.com.")
    }

    private func submit() {
        guard canSubmit else { return }
        email = AuthConstants.normalizedEmail(email)
        onSubmit()
    }
}

/// A form section footer: the explanation, and the error below it when there is one.
struct FormFooter: View {
    let text: LocalizedStringKey
    let error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            Text(text)
                .foregroundStyle(Palette.secondaryText)
            if let error {
                ErrorText(message: error, alignment: .leading)
                    .accessibilityIdentifier(AccessibilityID.Form.error)
            }
        }
    }
}

#Preview {
    NavigationStack {
        EmailEntryForm(email: .constant(""), footer: "We'll email you a code.", error: nil, isBusy: false) {}
            .navigationTitle("Continue with Email")
    }
}

#Preview("Footer with an error") {
    Form {
        Section {
            Text(verbatim: "a@b.co")
        } footer: {
            FormFooter(text: "We'll email you a 6-digit code.", error: "That code didn't work. Check it and try again.")
        }
    }
}
