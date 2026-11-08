import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// The first page of account setup over the welcome background: create a new account, or link one used on the web.
struct AccountChoiceView: View {
    let onCreate: () -> Void
    let onLink: () -> Void
    let onSignOut: () -> Void

    var body: some View {
        WelcomeLayout {
            AuthHero(
                title: "New to TV Box?",
                tagline: "Create an account, or link the one you already use on the web.",
                titleIdentifier: AccessibilityID.AccountSetup.choiceTitle
            )
        } actions: {
            // Plain titles: the link glyph's thin strokes anti-alias to grey and fail the contrast audit in light mode.
            GlassActionButton(title: "Create an Account", style: .prominent, action: onCreate)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.create)
            GlassActionButton(title: "I Already Have an Account", action: onLink)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.link)
            SecondaryTextButton(title: "Use a Different Sign-In", action: onSignOut)
                .padding(.top, Metrics.spacingSmall)
        }
        .toolbarVisibility(.hidden, for: .navigationBar)
    }
}

#Preview {
    NavigationStack {
        AccountChoiceView(onCreate: {}, onLink: {}, onSignOut: {})
    }
}
