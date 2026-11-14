import AuthenticationServices
import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// The welcome screen: the app icon over a drifting mesh, and Apple, passkey, and email sign-in pinned to the bottom like Apple's own.
struct SignInView: View {
    let authModel: AuthModel
    let offersSavedPasskey: Bool
    var onShowPrivacyPolicy: () -> Void

    @State private var showingEmail = false
    @Environment(\.authorizationController) private var authorizationController
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        WelcomeLayout {
            AuthHero()
        } actions: {
            actions
        }
        .sheet(isPresented: $showingEmail) {
            EmailSignInSheet(authModel: authModel)
        }
        .task {
            guard offersSavedPasskey else { return }
            await authModel.offerSavedPasskey { challenge in
                try await PasskeyAuthorizer.assertion(for: challenge, using: authorizationController, onlySaved: true)
            }
        }
    }

    @ViewBuilder private var actions: some View {
        signInWithAppleButton
        GlassActionButton(title: "Sign in with Passkey", systemImage: AppSymbols.passkey, isBusy: authModel.isSigningIn) {
            Task {
                await authModel.signInWithPasskey { challenge in
                    try await PasskeyAuthorizer.assertion(for: challenge, using: authorizationController)
                }
            }
        }
        .accessibilityIdentifier(AccessibilityID.SignIn.passkey)
        // No envelope glyph: its thin flap lines anti-alias to grey and fail the contrast audit in light mode.
        GlassActionButton(title: "Continue with Email") {
            authModel.dismissSignInError()
            showingEmail = true
        }
        .accessibilityIdentifier(AccessibilityID.SignIn.email)
        if let error = authModel.signInError, !showingEmail {
            ErrorText(message: error)
                .accessibilityIdentifier(AccessibilityID.Form.error)
        }
        SecondaryTextButton(title: "Privacy Policy", action: onShowPrivacyPolicy)
            .accessibilityIdentifier(AccessibilityID.SignIn.privacyPolicy)
            .padding(.top, Metrics.spacingSmall)
    }

    private var signInWithAppleButton: some View {
        SignInWithAppleButton(.signIn) { request in
            authModel.prepareAppleSignInRequest(request)
        } onCompletion: { result in
            Task { await authModel.handleAppleSignInResult(result.map(AppleCredential.init)) }
        }
        .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
        .frame(height: Metrics.controlHeight)
        .clipShape(Capsule())
    }
}

#Preview {
    SignInView(authModel: AuthModel(), offersSavedPasskey: false, onShowPrivacyPolicy: {})
}
