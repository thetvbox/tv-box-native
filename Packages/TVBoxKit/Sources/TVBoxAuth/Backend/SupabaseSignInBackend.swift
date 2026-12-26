import Foundation
import Supabase
import TVBoxCore

/// Apple, passkey, and email one-time-code sign-in against Supabase Auth and the passkey Edge Functions.
public final class SupabaseSignInBackend: SignInBackend {
    private let client: SupabaseClient
    private let edgeFunctions: EdgeFunctionClient

    public init(client: SupabaseClient) {
        self.client = client
        edgeFunctions = EdgeFunctionClient(client: client)
    }

    public func signInWithApple(idToken: String, rawNonce: String, fullName: PersonNameComponents?) async throws {
        _ = try await client.auth.signInWithIdToken(
            credentials: OpenIDConnectCredentials(provider: .apple, idToken: idToken, nonce: rawNonce)
        )

        // Save Apple's name in user metadata to prefill account setup.
        var metadata: [String: AnyJSON] = [:]
        if let given = fullName?.givenName { metadata[SupabaseSchema.Column.firstName] = .string(given) }
        if let family = fullName?.familyName { metadata[SupabaseSchema.Column.lastName] = .string(family) }
        if !metadata.isEmpty {
            _ = try? await client.auth.update(user: UserAttributes(data: metadata))
        }
    }

    public func beginPasskeySignIn() async throws -> PasskeyChallenge {
        let response: PasskeyOptionsResponse = try await edgeFunctions.invoke(
            SupabaseSchema.EdgeFunction.passkeyLoginOptions,
            body: EmptyBody()
        )
        guard let challenge = Data(base64URLEncoded: response.options.challenge) else {
            throw BackendError.server(String(localized: "The passkey challenge was malformed. Try again.", bundle: .module))
        }
        return PasskeyChallenge(id: response.challengeID, challenge: challenge)
    }

    public func completePasskeySignIn(challengeID: String, assertion: PasskeyAssertion) async throws {
        let tokens: SessionTokens = try await edgeFunctions.invoke(
            SupabaseSchema.EdgeFunction.passkeyLoginVerify,
            body: PasskeyVerifyBody(challengeID: challengeID, response: PasskeyAssertionPayload(assertion))
        )
        _ = try await client.auth.setSession(accessToken: tokens.accessToken, refreshToken: tokens.refreshToken)
    }

    public func sendEmailOTP(email: String) async throws {
        try await client.auth.signInWithOTP(email: email)
    }

    public func verifyEmailOTP(email: String, code: String) async throws {
        _ = try await client.auth.verifyOTP(email: email, token: code, type: .email)
    }
}
