import Foundation
import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct SupabaseAccountBackendTests {
    private let names = #"{"first_name":"Ada","last_name":"Lovelace"}"#
    private nonisolated static let uniqueViolation = #"{"code":"23505","message":"duplicate key value violates unique constraint \"%@\""}"#

    private func signedInBackend(
        email: String? = StubJSON.email,
        metadata: String = "{}",
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) async throws -> (SupabaseAccountBackend, StubServer) {
        let (server, client) = try await StubServer.signedIn(email: email, metadata: metadata, handler: handler)
        return (SupabaseAccountBackend(client: client, linkClient: server.makeClient()), server)
    }

    private nonisolated static func violation(of constraint: String) -> StubResponse {
        .json(String(format: uniqueViolation, constraint), status: 409)
    }

    @Test func usernameAvailabilityComesFromTheRPC() async throws {
        let (backend, server) = try await signedInBackend { _ in .json("true") }
        #expect(try await backend.isUsernameAvailable("ada"))
        #expect(server.requests(forPath: "/rest/v1/rpc/username_available").first?.body.contains(#""candidate":"ada""#) == true)
    }

    @Test func aTakenUsernameIsReportedUnavailable() async throws {
        let (backend, _) = try await signedInBackend { _ in .json("false") }
        #expect(try await backend.isUsernameAvailable("ada") == false)
    }

    @Test func anInvalidUsernameIsRejectedBeforeAnyRequest() async throws {
        let (backend, server) = try await signedInBackend { _ in .empty(status: 500) }
        await #expect(throws: AuthBackendError.invalidUsername) { try await backend.createAccount(username: "a!") }
        #expect(server.requests(forPath: "/rest/v1/users").isEmpty)
    }

    @Test func creatingAnAccountInsertsTheUserRow() async throws {
        let (backend, server) = try await signedInBackend(metadata: names) { _ in .empty(status: 201) }
        try await backend.createAccount(username: "ada")

        let insert = try #require(server.requests(forPath: "/rest/v1/users").first)
        #expect(insert.body.contains(#""email":"ada@example.com""#))
        #expect(insert.body.contains(#""username":"ada""#))
        #expect(insert.body.contains(#""full_name":"Ada Lovelace""#))
        #expect(insert.body.contains(#""auth_user_id""#))
    }

    @Test func anAccountWithoutNamesOmitsTheFullName() async throws {
        let (backend, server) = try await signedInBackend { _ in .empty(status: 201) }
        try await backend.createAccount(username: "ada")
        #expect(server.requests(forPath: "/rest/v1/users").first?.body.contains("full_name") == false)
    }

    @Test func aSessionWithoutAnEmailCannotCreateAnAccount() async throws {
        let (backend, _) = try await signedInBackend(email: nil) { _ in .empty(status: 201) }
        await #expect(throws: AuthBackendError.missingEmail) { try await backend.createAccount(username: "ada") }
    }

    @Test func aTakenUsernameFailsCreation() async throws {
        let (backend, _) = try await signedInBackend { _ in Self.violation(of: "users_username_key") }
        await #expect(throws: AuthBackendError.usernameTaken) { try await backend.createAccount(username: "ada") }
    }

    @Test func anExistingEmailFailsCreation() async throws {
        let (backend, _) = try await signedInBackend { _ in Self.violation(of: "users_email_key") }
        await #expect(throws: AuthBackendError.emailAlreadyRegistered) {
            try await backend.createAccount(username: "ada")
        }
    }

    @Test func otherInsertFailuresAreThrown() async throws {
        let (backend, _) = try await signedInBackend { _ in .json(#"{"message":"down"}"#, status: 500) }
        await #expect(throws: (any Error).self) { try await backend.createAccount(username: "ada") }
    }

    @Test func aLinkCodeIsSentWithoutCreatingAUser() async throws {
        let (backend, server) = try await signedInBackend { _ in .json("{}") }
        try await backend.sendLinkCode(email: "old@example.com")

        let request = try #require(server.requests(forPath: "/auth/v1/otp").first)
        #expect(request.body.contains(#""create_user":false"#))
    }

    @Test func aVerifiedLinkCodeLinksTheAccountAndEndsTheSecondSession() async throws {
        let (backend, server) = try await signedInBackend { request in
            switch request.path {
            case "/functions/v1/link-account": .json("{}")
            default: .empty(status: 204)
            }
        }
        try await backend.linkExistingAccount(email: "old@example.com", code: "123456")

        let link = try #require(server.requests(forPath: "/functions/v1/link-account").first)
        #expect(link.body.contains("secondary_access_token"))
        #expect(server.requests.last?.path == "/auth/v1/logout")
    }

    @Test func linkingSendsTheSecondLoginsTokenAndKeepsTheFirstSession() async throws {
        let secondaryToken = StubJSON.accessToken(subject: UUID(uuidString: "22222222-2222-2222-2222-222222222222") ?? UUID())
        let (server, client) = try await StubServer.signedIn { _ in .json("{}") }
        let linkServer = StubServer { request in
            request.path == "/auth/v1/verify" ? .json(StubJSON.session(accessToken: secondaryToken)) : .empty(status: 204)
        }
        let backend = SupabaseAccountBackend(client: client, linkClient: linkServer.makeClient())

        try await backend.linkExistingAccount(email: "old@example.com", code: "123456")

        let link = try #require(server.requests(forPath: "/functions/v1/link-account").first)
        #expect(link.authorization == "Bearer \(StubJSON.accessToken)")
        #expect(link.body.contains(secondaryToken))
        #expect(try await client.auth.session.accessToken == StubJSON.accessToken)
        let logout = try #require(linkServer.requests(forPath: "/auth/v1/logout").first)
        #expect(logout.authorization == "Bearer \(secondaryToken)")
    }

    @Test func aCodeThatYieldsNoSessionIsRejected() async {
        let server = StubServer { _ in .json(StubJSON.user()) }
        let backend = SupabaseAccountBackend(client: server.makeClient(), linkClient: server.makeClient())
        await #expect(throws: AuthBackendError.invalidCode) {
            try await backend.linkExistingAccount(email: "old@example.com", code: "123456")
        }
    }

    @Test func aRejectedLinkIsThrown() async throws {
        let (backend, server) = try await signedInBackend { request in
            request.path == "/functions/v1/link-account" ? .json(#"{"error":"not yours"}"#, status: 403) : .json(StubJSON.session())
        }
        await #expect(throws: BackendError.server("not yours")) {
            try await backend.linkExistingAccount(email: "old@example.com", code: "123456")
        }
        #expect(server.requests.last?.path == "/auth/v1/logout")
    }
}
