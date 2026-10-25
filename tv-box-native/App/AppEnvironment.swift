import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxOnboarding

/// The app's long-lived services for the launch mode: real Supabase backends, or offline stubs for UI tests.
struct AppEnvironment {
    let authModel: AuthModel
    let profileBackend: ProfileBackend

    init(mode: LaunchMode = .detect()) {
        switch mode {
        case .live:
            self = Self.live()
        case .uiTest(let scenario):
            self = Self.offline(scenario: scenario)
        }
    }

    private init(authModel: AuthModel, profileBackend: ProfileBackend) {
        self.authModel = authModel
        self.profileBackend = profileBackend
    }

    private static func offline(scenario: UITestScenario) -> AppEnvironment {
        let backend = OfflineBackend(scenario: scenario)
        return AppEnvironment(authModel: AuthModel(backend: backend), profileBackend: backend)
    }

    private static func live() -> AppEnvironment {
        let factory = SupabaseClientFactory(url: Secrets.supabaseURL, key: Secrets.supabaseAnonKey)
        let client = factory.makeClient()
        let authModel = AuthModel(
            session: SupabaseSessionBackend(client: client),
            signIn: SupabaseSignInBackend(client: client),
            account: SupabaseAccountBackend(client: client, linkClient: factory.makeEphemeralClient())
        )
        return AppEnvironment(authModel: authModel, profileBackend: SupabaseProfileBackend(client: client))
    }
}
