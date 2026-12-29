import Foundation
import Supabase
import TVBoxCore

/// Adds passkeys and deletes accounts through the Edge Functions, which hold the keys these need, and reads what the member may see.
final class SupabaseAccountSettingsBackend: AccountSettingsBackend {
    private let client: SupabaseClient
    private let edgeFunctions: EdgeFunctionClient

    init(client: SupabaseClient) {
        self.client = client
        edgeFunctions = EdgeFunctionClient(client: client)
    }

    func beginPasskeyRegistration() async throws -> PasskeyRegistrationChallenge {
        let response: PasskeyRegistrationOptionsResponse = try await edgeFunctions.invoke(
            SupabaseSchema.EdgeFunction.passkeyRegisterOptions,
            body: EmptyBody()
        )
        guard let challenge = Data(base64URLEncoded: response.options.challenge),
              let userID = Data(base64URLEncoded: response.options.user.id) else {
            throw BackendError.server(String(localized: "The passkey challenge was malformed. Try again.", bundle: .module))
        }
        let excluded = (response.options.excludeCredentials ?? []).compactMap { Data(base64URLEncoded: $0.id) }
        return PasskeyRegistrationChallenge(
            challenge: challenge,
            userID: userID,
            userName: response.options.user.name,
            excludedCredentialIDs: excluded
        )
    }

    func completePasskeyRegistration(_ registration: PasskeyRegistration) async throws {
        let _: EmptyResponse = try await edgeFunctions.invoke(
            SupabaseSchema.EdgeFunction.passkeyRegisterVerify,
            body: PasskeyRegistrationBody(response: PasskeyRegistrationPayload(registration))
        )
    }

    func fetchPasskeys() async throws -> [Passkey] {
        try await client.rpc(SupabaseSchema.RPC.myPasskeys).execute().value
    }

    func removePasskey(id: UUID) async throws {
        try await client.rpc(SupabaseSchema.RPC.removePasskey, params: [SupabaseSchema.Column.passkey: id]).execute()
    }

    func fetchLogins() async throws -> [LinkedLogin] {
        try await client.rpc(SupabaseSchema.RPC.myLogins).execute().value
    }

    func deleteAccount() async throws {
        let _: EmptyResponse = try await edgeFunctions.invoke(SupabaseSchema.EdgeFunction.deleteAccount, body: DeleteAccountBody())
    }
}
