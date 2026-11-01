import Foundation
import Testing
import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct SupabaseSignInBackendTests {
    private let challengeJSON = #"{"options":{"challenge":"AQID"},"challenge_id":"challenge-1"}"#
    private let assertion = PasskeyAssertion(
        credentialID: Data([1]),
        clientDataJSON: Data([2]),
        authenticatorData: Data([3]),
        signature: Data([4]),
        userHandle: Data([5])
    )

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseSignInBackend, StubServer) {
        let server = StubServer(handler: handler)
        return (SupabaseSignInBackend(client: server.makeClient()), server)
    }

    @Test func emailCodeIsRequestedFromAuth() async throws {
        let (backend, server) = makeBackend { _ in .json("{}") }
        try await backend.sendEmailOTP(email: StubJSON.email)
        #expect(server.requests.first?.path == "/auth/v1/otp")
        #expect(server.requests.first?.body.contains(StubJSON.email) == true)
    }

    @Test func emailCodeFailuresAreThrown() async {
        let (backend, _) = makeBackend { _ in .json(#"{"error_code":"over_email_send_rate_limit","msg":"slow down"}"#, status: 429) }
        await #expect(throws: (any Error).self) { try await backend.sendEmailOTP(email: StubJSON.email) }
    }

    @Test func aCorrectCodeEstablishesASession() async throws {
        let server = StubServer { _ in .json(StubJSON.session()) }
        let client = server.makeClient()
        try await SupabaseSignInBackend(client: client).verifyEmailOTP(email: StubJSON.email, code: "123456")
        #expect(server.requests.first?.path == "/auth/v1/verify")
        #expect(try await client.auth.session.accessToken == StubJSON.accessToken)
    }

    @Test func aWrongCodeIsRejected() async {
        let (backend, _) = makeBackend { _ in .json(#"{"error_code":"otp_expired","msg":"Token has expired or is invalid"}"#, status: 403) }
        await #expect(throws: (any Error).self) { try await backend.verifyEmailOTP(email: StubJSON.email, code: "000000") }
    }

    @Test func appleSignInSavesTheNameInUserMetadata() async throws {
        let (backend, server) = makeBackend { request in
            request.path == "/auth/v1/user" ? .json(StubJSON.user()) : .json(StubJSON.session())
        }
        var name = PersonNameComponents()
        name.givenName = "Ada"
        name.familyName = "Lovelace"

        try await backend.signInWithApple(idToken: "id-token", rawNonce: "nonce", fullName: name)

        let update = try #require(server.requests(forPath: "/auth/v1/user").first)
        #expect(update.body.contains(#""first_name":"Ada""#))
        #expect(update.body.contains(#""last_name":"Lovelace""#))
    }

    @Test func appleSignInWithoutANameSkipsTheMetadataUpdate() async throws {
        let (backend, server) = makeBackend { _ in .json(StubJSON.session()) }
        try await backend.signInWithApple(idToken: "id-token", rawNonce: "nonce", fullName: nil)
        #expect(server.requests.map(\.path) == ["/auth/v1/token"])
    }

    @Test func appleSignInFailuresAreThrown() async {
        let (backend, _) = makeBackend { _ in .json(#"{"error_code":"bad_jwt","msg":"bad token"}"#, status: 400) }
        await #expect(throws: (any Error).self) {
            try await backend.signInWithApple(idToken: "id-token", rawNonce: "nonce", fullName: nil)
        }
    }

    @Test func beginningAPasskeySignInReturnsTheServerChallenge() async throws {
        let (backend, server) = makeBackend { _ in .json(challengeJSON) }
        let challenge = try await backend.beginPasskeySignIn()
        #expect(challenge == PasskeyChallenge(id: "challenge-1", challenge: Data([1, 2, 3])))
        #expect(server.requests.first?.path == "/functions/v1/passkey-login-options")
    }

    @Test func aMalformedChallengeIsRejected() async {
        let (backend, _) = makeBackend { _ in .json(#"{"options":{"challenge":"!!!"},"challenge_id":"challenge-1"}"#) }
        await #expect(throws: BackendError.self) { try await backend.beginPasskeySignIn() }
    }

    @Test func aPasskeyOptionsFailureSurfacesTheServerMessage() async {
        let (backend, _) = makeBackend { _ in .json(#"{"error":"no passkeys"}"#, status: 400) }
        await #expect(throws: BackendError.server("no passkeys")) { try await backend.beginPasskeySignIn() }
    }

    @Test func completingAPasskeySignInInstallsTheReturnedSession() async throws {
        let tokens = #"{"access_token":"\#(StubJSON.accessToken)","refresh_token":"refresh"}"#
        let server = StubServer { request in
            request.path == "/auth/v1/user" ? .json(StubJSON.user()) : .json(tokens)
        }
        let client = server.makeClient()

        try await SupabaseSignInBackend(client: client).completePasskeySignIn(challengeID: "challenge-1", assertion: assertion)

        let verify = try #require(server.requests(forPath: "/functions/v1/passkey-login-verify").first)
        #expect(verify.body.contains(#""challenge_id":"challenge-1""#))
        #expect(verify.body.contains(#""type":"public-key""#))
        let session = try await client.auth.session
        #expect(session.accessToken == StubJSON.accessToken)
        #expect(session.refreshToken == "refresh")
        #expect(session.user.id == StubJSON.userID)
    }

    @Test func aRejectedPasskeyAssertionIsThrown() async {
        let (backend, _) = makeBackend { _ in .json(#"{"error":"invalid assertion"}"#, status: 401) }
        await #expect(throws: BackendError.server("invalid assertion")) {
            try await backend.completePasskeySignIn(challengeID: "challenge-1", assertion: assertion)
        }
    }
}
