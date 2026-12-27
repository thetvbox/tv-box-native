import Supabase
import TVBoxCore

public extension AuthModel {
    /// Signing in and accounts on the TV Box server; `linkClient` signs in to an earlier account beside the member's own session.
    static func supabase(
        client: SupabaseClient, linkClient: SupabaseClient, appCheck: any AppCheck, history: DeviceHistory
    ) -> AuthModel {
        AuthModel(
            session: SupabaseSessionBackend(client: client),
            signIn: SupabaseSignInBackend(client: client),
            account: SupabaseAccountBackend(client: client, linkClient: linkClient, appCheck: appCheck),
            settings: SupabaseAccountSettingsBackend(client: client),
            history: history
        )
    }
}
