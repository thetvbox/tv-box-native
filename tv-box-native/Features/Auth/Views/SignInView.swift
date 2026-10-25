import AuthenticationServices
import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Sign-in screen: Apple, passkey, or email + one-time code, morphing between email and code steps.
struct SignInView: View {
    let authModel: AuthModel
    var onShowPrivacyPolicy: () -> Void

    private enum Step: Hashable {
        case email
        case code(email: String)
    }

    @State private var step: Step = .email
    @State private var email = ""
    @State private var code = ""
    @State private var isBusy = false
    @Namespace private var glassNamespace
    @Environment(\.authorizationController) private var authorizationController
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingExtraLarge) {
                AuthHero()
                    .padding(.top, Metrics.spacingScreenTop)

                GlassEffectContainer(spacing: Metrics.spacingMedium) {
                    VStack(spacing: Metrics.spacingMedium) {
                        signInWithAppleButton
                        passkeyButton
                        orDivider
                        emailOrCodeStep
                    }
                    .motionSensitiveAnimation(value: step)
                }
                .frame(maxWidth: Metrics.formMaxWidth)
                .padding(.horizontal, Metrics.spacingLarge)

                if let error = authModel.signInError {
                    ErrorText(message: error)
                        .accessibilityIdentifier(AccessibilityID.Form.error)
                        .padding(.horizontal, Metrics.spacingLarge)
                }

                SecondaryTextButton(title: "Privacy Policy", action: onShowPrivacyPolicy)
                    .accessibilityIdentifier(AccessibilityID.SignIn.privacyPolicy)
                    .padding(.bottom, Metrics.spacingLarge)
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var orDivider: some View {
        HStack {
            dividerLine
            Text("or")
                .font(.caption)
                .foregroundStyle(.secondary)
            dividerLine
        }
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(.quaternary)
            .frame(height: Metrics.dividerThickness)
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
        .glassEffectID(AuthViewConstants.GlassID.apple, in: glassNamespace)
    }

    private var passkeyButton: some View {
        GlassActionButton(title: "Sign in with Passkey", systemImage: AppSymbols.passkey) {
            Task {
                await authModel.signInWithPasskey { challenge in
                    try await PasskeyAuthorizer.assertion(for: challenge, using: authorizationController)
                }
            }
        }
        .glassEffectID(AuthViewConstants.GlassID.passkey, in: glassNamespace)
        .accessibilityIdentifier(AccessibilityID.SignIn.passkey)
    }

    @ViewBuilder
    private var emailOrCodeStep: some View {
        switch step {
        case .email:
            EmailEntryForm(
                email: $email,
                submitTitle: isBusy ? "Sending…" : "Continue",
                isBusy: isBusy,
                glassNamespace: glassNamespace
            ) {
                Task { await submitEmail() }
            }
            .transition(.opacity)
        case .code(let email):
            CodeEntryForm(
                email: email,
                code: $code,
                isBusy: isBusy,
                glassNamespace: glassNamespace,
                onComplete: { Task { await verifyCode(email: email) } },
                onChangeEmail: {
                    step = .email
                    code = ""
                }
            )
            .transition(.opacity)
        }
    }

    private func submitEmail() async {
        isBusy = true
        defer { isBusy = false }
        if await authModel.sendEmailOTP(email: email) {
            step = .code(email: email)
        }
    }

    private func verifyCode(email: String) async {
        isBusy = true
        defer { isBusy = false }
        await authModel.verifyEmailOTP(email: email, code: code)
    }
}

#Preview {
    SignInView(authModel: AuthModel(), onShowPrivacyPolicy: {})
}
