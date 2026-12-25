import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// Shown when a session exists but no account matched: the setup form, with linking an existing account one push away.
struct LinkOrCreateView: View {
    let authModel: AuthModel
    @State private var model: AccountSetupModel
    @State private var path: [Route] = []
    @State private var email = ""
    @State private var code = ""

    private enum Route: Hashable {
        case linkEmail
        case linkCode(email: String)
    }

    init(authModel: AuthModel) {
        self.authModel = authModel
        _model = State(initialValue: authModel.makeAccountSetupModel())
    }

    var body: some View {
        NavigationStack(path: $path) {
            CreateAccountView(
                model: model,
                onLinkExisting: { path.append(.linkEmail) },
                onCancel: { Task { await authModel.signOut() } }
            )
            .readableContentWidth(Metrics.formMaxWidth)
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
        case .linkEmail:
            EmailEntryForm(
                email: $email,
                footer: "Enter the email on your TV Box account. We'll send it a code, then this sign-in opens that account from now on.",
                error: model.errorMessage,
                isBusy: model.isBusy
            ) {
                Task {
                    guard await model.sendLinkCode(email: email) else { return }
                    code = ""
                    path.append(.linkCode(email: email))
                }
            }
            .fittingNavigationTitle(Text("Connect Your Account"))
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
