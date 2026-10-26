import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// First step of account setup: create a new account or link an existing one.
struct AccountChoiceView: View {
    let onCreate: () -> Void
    let onLink: () -> Void

    var body: some View {
        VStack(spacing: Metrics.spacingMedium) {
            Text("New to TV Box?")
                .font(.title3.bold())
                .accessibilityIdentifier(AccessibilityID.AccountSetup.choiceTitle)
                .accessibilityAddTraits(.isHeader)
            Text("Create an account, or link one you already use on the web or in the older app.")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
                .multilineTextAlignment(.center)

            GlassActionButton(title: "Create an account", style: .prominent, action: onCreate)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.create)
            GlassActionButton(title: "I already have an account", action: onLink)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.link)
        }
    }
}

#Preview {
    AccountChoiceView(onCreate: {}, onLink: {})
        .padding()
}
