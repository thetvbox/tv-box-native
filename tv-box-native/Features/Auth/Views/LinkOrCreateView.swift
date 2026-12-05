import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Shown when a session exists but no account matched: a welcome page that pushes Create Account or Link Account forms.
struct LinkOrCreateView: View {
    let authModel: AuthModel
    @State private var model: AccountSetupModel
    @State private var path: [Route] = []
    @State private var email = ""
    @State private var code = ""

    private enum Route: Hashable {
        case create
        case linkEmail
        case linkCode(email: String)
    }

    init(authModel: AuthModel) {
        self.authModel = authModel
        _model = State(initialValue: authModel.makeAccountSetupModel())
    }

    var body: some View {
        NavigationStack(path: $path) {
            AccountChoiceView(
                onCreate: { path.append(.create) },
                onLink: { path.append(.linkEmail) },
                onSignOut: { Task { await authModel.signOut() } }
            )
            .navigationDestination(for: Route.self) { route in
                destination(route)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .onChange(of: path) { model.dismissError() }
    }

    /// Each setup page, its fields kept to the sign-in buttons' width on a wide screen.
    private func destination(_ route: Route) -> some View {
        page(route).readableContentWidth(Metrics.formMaxWidth)
    }

    @ViewBuilder
    private func page(_ route: Route) -> some View {
        switch route {
        case .create:
            CreateAccountView(model: model)
                .navigationTitle("Create Account")
        case .linkEmail:
            EmailEntryForm(
                email: $email,
                footer: "Enter the email on the account you already use. We'll send it a code to confirm it's yours.",
                error: model.errorMessage,
                isBusy: model.isBusy
            ) {
                Task {
                    guard await model.sendLinkCode(email: email) else { return }
                    code = ""
                    path.append(.linkCode(email: email))
                }
            }
            .navigationTitle("Link Account")
        case .linkCode(let address):
            CodeEntryForm(
                email: address,
                code: $code,
                error: model.errorMessage,
                isBusy: model.isBusy,
                onComplete: {
                    Task {
                        await model.linkAccount(email: address, code: code)
                        if model.errorMessage != nil { code = "" }
                    }
                },
                onResend: {
                    code = ""
                    Task { await model.sendLinkCode(email: address) }
                },
                onChangeEmail: {
                    code = ""
                    path.removeLast()
                }
            )
            .navigationTitle("Check Your Email")
        }
    }
}

#Preview {
    LinkOrCreateView(authModel: AuthModel())
}
