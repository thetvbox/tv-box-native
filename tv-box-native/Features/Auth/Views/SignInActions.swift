import AuthenticationServices
import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Apple, passkey, and email sign-in, and what signing in agrees to; the same on the welcome screen and in the sheet over a page.
struct SignInActions: View {
    let authModel: AuthModel
    let offersSavedPasskey: Bool

    @State private var showingEmail = false
    @State private var legalDocument: LegalDocument?
    @Environment(\.authorizationController) private var authorizationController
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        signInWithAppleButton
            .sheet(isPresented: $showingEmail) { EmailSignInSheet(authModel: authModel) }
            .task { await offerSavedPasskey() }
        GlassActionButton(
            title: "Sign in with Passkey",
            systemImage: AppSymbols.passkey,
            isBusy: authModel.signingInWith == .passkey
        ) {
            Task { await authModel.signInWithPasskey(authorize: PasskeyAuthorizer.assertion(using: authorizationController)) }
        }
        .disabled(authModel.isSigningIn)
        .accessibilityIdentifier(AccessibilityID.SignIn.passkey)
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
            .sheet(item: $legalDocument) { document in
                NavigationStack {
                    document.page
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                CloseButton { legalDocument = nil }
                            }
                        }
                }
            }
    }

    /// The agreement signing in makes, its links opening each document here rather than in Safari, like Apple's own sign-up screens.
    private var consent: some View {
        LinkedText(agreement) { url in
            legalDocument = LegalDocument(link: url) ?? legalDocument
        }
    }

    private var agreement: AttributedString {
        AttributedString(localized: "By continuing, you agree to TV Box's \(LegalDocument.terms.link) and \(LegalDocument.privacy.link).")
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
    VStack { SignInActions(authModel: AuthModel(), offersSavedPasskey: false) }
        .padding()
}
