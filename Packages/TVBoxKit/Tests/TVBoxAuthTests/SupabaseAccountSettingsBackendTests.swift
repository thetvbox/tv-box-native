import Foundation
import Testing
import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct SupabaseAccountSettingsBackendTests {
    private let optionsJSON = #"{"options":{"challenge":"AQID","user":{"id":"BAU","name":"ada"}}}"#
    private let registration = PasskeyRegistration(credentialID: Data([251, 255]), clientDataJSON: Data([1]), attestationObject: Data([2]))

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseAccountSettingsBackend, StubServer) {
        let server = StubServer(handler: handler)
        return (SupabaseAccountSettingsBackend(client: server.makeClient()), server)
    }

    @Test func beginningARegistrationReturnsTheChallengeAndWhoItsFor() async throws {
        let (backend, server) = makeBackend { _ in .json(optionsJSON) }

        let challenge = try await backend.beginPasskeyRegistration()

        #expect(challenge == PasskeyRegistrationChallenge(challenge: Data([1, 2, 3]), userID: Data([4, 5]), userName: "ada"))
        #expect(server.requests.first?.path == "/functions/v1/passkey-register-options")
    }

    @Test func passkeysAlreadySavedAreExcluded() async throws {
        let json = #"{"options":{"challenge":"AQID","user":{"id":"BAU","name":"ada"},"excludeCredentials":[{"id":"-_8"},{"id":"!!!"}]}}"#
        let (backend, _) = makeBackend { _ in .json(json) }

        let challenge = try await backend.beginPasskeyRegistration()

        #expect(challenge.excludedCredentialIDs == [Data([251, 255])])
    }

    @Test func aMalformedRegistrationChallengeIsRejected() async {
        let (backend, _) = makeBackend { _ in .json(#"{"options":{"challenge":"AQID","user":{"id":"!!!","name":"ada"}}}"#) }
        await #expect(throws: BackendError.self) { _ = try await backend.beginPasskeyRegistration() }
    }

    @Test func completingARegistrationSendsTheWebAuthnResponse() async throws {
        let (backend, server) = makeBackend { _ in .json(#"{"ok":true}"#) }

        try await backend.completePasskeyRegistration(registration)

        let verify = try #require(server.requests(forPath: "/functions/v1/passkey-register-verify").first)
        #expect(verify.body.contains(#""id":"-_8""#))
        #expect(verify.body.contains(#""attestationObject":"Ag""#))
        #expect(verify.body.contains(#""type":"public-key""#))
    }

    @Test func aRefusedRegistrationSurfacesTheServerMessage() async {
        let (backend, _) = makeBackend { _ in .json(#"{"error":"This passkey is already registered."}"#, status: 409) }
        await #expect(throws: BackendError.server("This passkey is already registered.")) {
            try await backend.completePasskeyRegistration(registration)
        }
    }

    @Test func deletingTheAccountSendsTheConfirmation() async throws {
        let (backend, server) = makeBackend { _ in .json(#"{"ok":true}"#) }

        try await backend.deleteAccount()

        let request = try #require(server.requests(forPath: "/functions/v1/delete-account").first)
        #expect(request.body.contains(#""confirm":"DELETE""#))
    }

    @Test func aFailedDeleteSurfacesTheServerMessage() async {
        let (backend, _) = makeBackend { _ in .json(#"{"error":"Couldn't delete your account. Try again."}"#, status: 500) }
        await #expect(throws: BackendError.server("Couldn't delete your account. Try again.")) { try await backend.deleteAccount() }
    }
}
