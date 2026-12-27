import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// The welcome screen: the app icon over a drifting mesh, with the ways to sign in pinned to the bottom like Apple's own.
struct SignInView: View {
    let authModel: AuthModel
    let offersSavedPasskey: Bool

    var body: some View {
        WelcomeLayout {
            AuthHero()
        } actions: {
            SignInActions(authModel: authModel, offersSavedPasskey: offersSavedPasskey)
        }
    }
}

#Preview {
    SignInView(authModel: AuthModel(), offersSavedPasskey: false)
}
