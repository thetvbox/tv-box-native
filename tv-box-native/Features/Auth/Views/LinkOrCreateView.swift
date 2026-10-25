import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Shown when a session exists but no account matched: create one, or link an existing one by its email.
struct LinkOrCreateView: View {
    let authModel: AuthModel
    @State private var model: AccountSetupModel
    @State private var mode: Mode = .choose
    @State private var email = ""
    @State private var code = ""

    private enum Mode: Equatable {
        case choose
        case create
        case linkEmail
        case linkCode(email: String)
    }

    init(authModel: AuthModel) {
        self.authModel = authModel
        _model = State(initialValue: authModel.makeAccountSetupModel())
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingExtraLarge) {
                AuthHero()
                    .padding(.top, Metrics.spacingScreenTop)

                GlassEffectContainer(spacing: Metrics.spacingMedium) {
                    VStack(spacing: Metrics.spacingMedium) {
                        content
                    }
                }
                .frame(maxWidth: Metrics.formMaxWidth)
                .padding(.horizontal, Metrics.spacingLarge)

                if let message = model.errorMessage {
                    ErrorText(message: message)
                        .accessibilityIdentifier(AccessibilityID.Form.error)
                        .padding(.horizontal, Metrics.spacingLarge)
                }

                SecondaryTextButton(title: "Use a different sign-in") {
                    Task { await authModel.signOut() }
                }
                .padding(.bottom, Metrics.spacingLarge)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .motionSensitiveAnimation(value: mode)
    }

    @ViewBuilder
    private var content: some View {
        switch mode {
        case .choose:
            AccountChoiceView(onCreate: { mode = .create }, onLink: { mode = .linkEmail })
        case .create:
            CreateAccountView(model: model) { mode = .choose }
        case .linkEmail:
            LinkEmailView(model: model, email: $email, onCodeSent: { mode = .linkCode(email: email) }, onBack: { mode = .choose })
        case .linkCode(let email):
            CodeEntryForm(
                email: email,
                code: $code,
                isBusy: model.isBusy,
                onComplete: { Task { await model.linkAccount(email: email, code: code) } },
                onChangeEmail: {
                    code = ""
                    mode = .linkEmail
                }
            )
        }
    }
}

#Preview {
    LinkOrCreateView(authModel: AuthModel())
}
