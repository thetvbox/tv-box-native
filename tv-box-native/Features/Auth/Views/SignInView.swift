import AuthenticationServices
import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// The welcome screen: the app icon over a drifting mesh, and Apple, passkey, and email sign-in pinned to the bottom like Apple's own.
struct SignInView: View {
    let authModel: AuthModel
    let offersSavedPasskey: Bool
    var onShowLegal: (LegalDocument) -> Void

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
        .task { await offerSavedPasskey() }
    }

    @ViewBuilder private var actions: some View {
        signInWithAppleButton
        GlassActionButton(
            title: "Sign in with Passkey",
            systemImage: AppSymbols.passkey,
            isBusy: authModel.signingInWith == .passkey
        ) {
            Task { await authModel.signInWithPasskey(authorize: PasskeyAuthorizer.assertion(using: authorizationController)) }
        }
        .disabled(authModel.isSigningIn)
        .accessibilityIdentifier(AccessibilityID.SignIn.passkey)
        // No envelope glyph: its thin flap lines anti-alias to grey and fail the contrast audit in light mode.
        GlassActionButton(title: "Continue with Email") {
            authModel.dismissSignInError()
            showingEmail = true
        }
        .disabled(authModel.isSigningIn)
        .accessibilityIdentifier(AccessibilityID.SignIn.email)
        if let error = authModel.signInError, !showingEmail {
            ErrorText(message: error)
                .accessibilityIdentifier(AccessibilityID.Form.error)
        }
        consent
            .padding(.top, Metrics.spacingSmall)
    }

    /// The agreement signing in makes, its links opening each document here rather than in Safari, like Apple's own sign-up screens.
    private var consent: some View {
        Text("By continuing, you agree to TV Box's \(LegalDocument.terms.link) and \(LegalDocument.privacy.link).")
            .font(.footnote)
            .foregroundStyle(Palette.secondaryText)
            .multilineTextAlignment(.center)
            .environment(\.openURL, OpenURLAction { url in
                guard let document = LegalDocument(link: url) else { return .systemAction }
                onShowLegal(document)
                return .handled
            })
    }

    /// Puts up iOS's sheet for a passkey already on this device, once; UI tests skip it, as they can't answer that sheet.
    private func offerSavedPasskey() async {
        guard offersSavedPasskey else { return }
        await authModel.offerSavedPasskey(authorize: PasskeyAuthorizer.assertion(using: authorizationController, onlySaved: true))
    }

    private var signInWithAppleButton: some View {
        // "Continue" because the same button signs in a member and starts a new account, as Apple suggests for one flow.
        SignInWithAppleButton(.continue) { request in
            authModel.prepareAppleSignInRequest(request)
        } onCompletion: { result in
            Task { await authModel.handleAppleSignInResult(result.map(AppleCredential.init)) }
        }
        .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
        // The system button keeps the style it was made with, so a change of appearance makes a new one.
        .id(colorScheme)
        .frame(height: Metrics.controlHeight)
        .clipShape(Capsule())
        .overlay {
            if authModel.signingInWith == .apple {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.regularMaterial, in: .capsule)
            }
        }
        .disabled(authModel.isSigningIn)
        .accessibilityIdentifier(AccessibilityID.SignIn.apple)
    }
}

#Preview {
    SignInView(authModel: AuthModel(), offersSavedPasskey: false) { _ in }
}
