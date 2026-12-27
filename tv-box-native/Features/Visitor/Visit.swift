import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxData

/// Someone looking around without an account, and what their pages need to ask them for one.
@MainActor
struct Visit {
    let gate: AccountGate
    let authModel: AuthModel
    let routes: AppRoutes
    let offersSavedPasskey: Bool

    /// Who the link they opened is about, whose profile takes an account to see.
    var person: String? {
        guard gate.request == nil, case .username(let name) = routes.activityPath.last else { return nil }
        return name
    }

    /// Forgets what was tapped when the sheet is closed; signing in takes the page away with everything still held.
    func sheetClosed() {
        guard authModel.phase == .browsing, !authModel.isSigningIn else { return }
        gate.cancel()
        routes.activityPath = []
    }
}

extension EnvironmentValues {
    /// Set while someone looks around without an account; nil for a member.
    @Entry var visit: Visit?
}

extension View {
    /// Lets the sign-in sheet go up over this page when something on it needs an account.
    func asksForAccount() -> some View {
        modifier(AccountAsker())
    }
}

/// Puts up the sign-in sheet while its page is the one on top, since a sheet can only go over whatever is there.
private struct AccountAsker: ViewModifier {
    @State private var page = UUID()
    @Environment(\.visit) private var visit

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: isAsking) {
                if let visit {
                    SignInSheet(visit: visit)
                        .onAppear { visit.gate.sheetAppeared() }
                        .onDisappear { visit.gate.sheetDisappeared() }
                }
            }
            .onAppear { visit?.gate.opened(page) }
            .onDisappear { visit?.gate.closed(page) }
    }

    private var isAsking: Binding<Bool> {
        Binding { visit?.gate.asks(over: page) ?? false } set: { isUp in
            if !isUp { visit?.sheetClosed() }
        }
    }
}
