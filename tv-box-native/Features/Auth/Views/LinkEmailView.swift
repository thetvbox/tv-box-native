import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Collects the existing account's email and sends it a confirmation code.
struct LinkEmailView: View {
    let model: AccountSetupModel
    @Binding var email: String
    let onCodeSent: () -> Void
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            Text("Link your account")
                .font(.title3.bold())
            Text("Enter the email on your existing account. We'll send it a code to confirm it's yours.")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
                .multilineTextAlignment(.center)

            EmailEntryForm(email: $email, submitTitle: model.isBusy ? "Sending…" : "Send code", isBusy: model.isBusy) {
                Task {
                    if await model.sendLinkCode(email: email) { onCodeSent() }
                }
            }

            SecondaryTextButton(title: "Back", action: onBack)
        }
    }
}

#Preview {
    LinkEmailView(model: AuthModel().makeAccountSetupModel(), email: .constant(""), onCodeSent: {}, onBack: {})
        .padding()
}
