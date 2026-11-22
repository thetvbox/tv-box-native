import Foundation
import Supabase
import TVBoxCore

/// Adds passkeys and deletes accounts through the Edge Functions, which hold the keys these need.
public final class SupabaseAccountSettingsBackend: AccountSettingsBackend {
    private let edgeFunctions: EdgeFunctionClient

    public init(client: SupabaseClient) {
        edgeFunctions = EdgeFunctionClient(client: client)
    }

    public func beginPasskeyRegistration() async throws -> PasskeyRegistrationChallenge {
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

    public func completePasskeyRegistration(_ registration: PasskeyRegistration) async throws {
        let _: EmptyResponse = try await edgeFunctions.invoke(
            SupabaseSchema.EdgeFunction.passkeyRegisterVerify,
            body: PasskeyRegistrationBody(response: PasskeyRegistrationPayload(registration))
        )
    }

    public func deleteAccount() async throws {
        let _: EmptyResponse = try await edgeFunctions.invoke(SupabaseSchema.EdgeFunction.deleteAccount, body: DeleteAccountBody())
    }
}
