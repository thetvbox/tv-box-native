import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Email sign-in in a sheet: the address, then the emailed code pushed on top, with Back to change the address.
struct EmailSignInSheet: View {
    let authModel: AuthModel
    @State private var email = ""
    @State private var code = ""
    @State private var codeSentTo: [String] = []
    @State private var isBusy = false
    @State private var height = PresentationDetent.medium
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack(path: $codeSentTo) {
            EmailEntryForm(
                email: $email,
                footer: "We'll email you a 6-digit code. No password needed.",
                error: codeSentTo.isEmpty ? authModel.signInError : nil,
                isBusy: isBusy
            ) {
                Task { await sendCode() }
            }
            .navigationTitle("Continue with Email")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CloseButton { dismiss() }
                        .accessibilityIdentifier(AccessibilityID.SignIn.emailClose)
                }
            }
            .navigationDestination(for: String.self) { address in
                CodeEntryForm(
                    email: address,
                    code: $code,
                    error: authModel.signInError,
                    isBusy: isBusy,
                    onComplete: { Task { await verify(address) } },
                    onResend: { Task { await resend(to: address) } },
                    onChangeEmail: {
                        code = ""
                        authModel.dismissSignInError()
                        codeSentTo.removeAll()
                    }
                )
                .navigationTitle("Check Your Email")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        .presentationDetents([.medium, .large], selection: $height)
        // An email error belongs to this sheet, not the welcome screen it closes back to.
        .onDisappear { authModel.dismissSignInError() }
    }

    private func sendCode() async {
        isBusy = true
        defer { isBusy = false }
        if await authModel.sendEmailOTP(email: email) {
            code = ""
            // As tall as the keyboard already makes it, or the sheet drops and springs back while one keyboard replaces the other.
            height = .large
            codeSentTo = [email]
        }
    }

    /// Sends a fresh code to the same address, for one that never arrived or has expired.
    private func resend(to address: String) async {
        isBusy = true
        defer { isBusy = false }
        code = ""
        await authModel.sendEmailOTP(email: address)
    }

    private func verify(_ address: String) async {
        isBusy = true
        defer { isBusy = false }
        await authModel.verifyEmailOTP(email: address, code: code)
        if authModel.signInError != nil { code = "" }
    }
}

#Preview {
    EmailSignInSheet(authModel: AuthModel())
}
