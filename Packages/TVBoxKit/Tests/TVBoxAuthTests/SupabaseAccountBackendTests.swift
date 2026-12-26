import Foundation
import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxOnboarding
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
        return (SupabaseAccountBackend(client: client, linkClient: server.makeClient(), appCheck: NoAppCheck()), server)
    }

    private nonisolated static let birthday = Date(timeIntervalSince1970: 631_195_200)

    private func newAccount(username: String = "ada", names: ProfileNames = ProfileNames(first: "Ada", last: "Lovelace")) -> NewAccount {
        NewAccount(username: username, names: names, birthday: Self.birthday)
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
        await #expect(throws: AuthBackendError.invalidUsername) { try await backend.createAccount(newAccount(username: "a!")) }
        #expect(server.requests(forPath: "/rest/v1/users").isEmpty)
    }

    @Test func creatingAnAccountInsertsTheUserRowThenSavesTheBirthdayAndCompletesTheProfile() async throws {
        let (backend, server) = try await signedInBackend { request in
            request.path == "/rest/v1/users" && request.method == "PATCH" ? .json(#"[{"id":"\#(UUID())"}]"#) : .empty(status: 201)
        }
        try await backend.createAccount(newAccount())

        let insert = try #require(server.requests(forPath: "/rest/v1/users").first)
        #expect(insert.body.contains(#""email":"ada@example.com""#))
        #expect(insert.body.contains(#""username":"ada""#))
        #expect(insert.body.contains(#""full_name":"Ada Lovelace""#))
        #expect(insert.body.contains(#""auth_user_id""#))
        #expect(server.requests(forPath: "/rest/v1/user_private_profile").first?.body.contains("1990-01-01") == true)
        #expect(server.requests(forPath: "/rest/v1/users").last?.body.contains("profile_completed_at") == true)
    }

    @Test func theAppProvesItselfBeforeTheAccountIsMade() async throws {
        let (server, client) = try await StubServer.signedIn { _ in .empty(status: 201) }
        let check = CountingAppCheck(server: server)
        let backend = SupabaseAccountBackend(client: client, linkClient: server.makeClient(), appCheck: check)
        try await backend.createAccount(newAccount())
        #expect(check.accountsWhenAsked == [0])
        #expect(!server.requests(forPath: "/rest/v1/users").isEmpty)
    }

    @Test func anAccountRefusedForWantOfProofSaysSo() async throws {
        let refusal = #"{"code":"42501","message":"Update TV Box from the App Store, then create your account.","hint":"app_check"}"#
        let (backend, _) = try await signedInBackend { _ in .json(refusal, status: 403) }
        await #expect(throws: AuthBackendError.appNotConfirmed) { try await backend.createAccount(newAccount()) }
        #expect(AuthBackendError.appNotConfirmed.errorDescription?.contains("Apple") == true)
    }

    @Test func anAccountWhoseBirthdayFailsToSaveIsStillCreatedAndLeftIncomplete() async throws {
        let (backend, server) = try await signedInBackend { request in
            request.path == "/rest/v1/user_private_profile" ? .json(#"{"message":"down"}"#, status: 500) : .empty(status: 201)
        }
        try await backend.createAccount(newAccount())

        #expect(server.requests(forPath: "/rest/v1/users").count == 1, "the profile is not marked complete")
    }

    @Test func theSignedInLoginCarriesItsEmailAndAppleName() async throws {
        let (backend, _) = try await signedInBackend(email: "Ada@Example.com", metadata: names) { _ in .empty(status: 201) }
        #expect(await backend.signedInLogin() == SignedInLogin(email: "ada@example.com", firstName: "Ada", lastName: "Lovelace"))
    }

    @Test func noSessionHasNoSignedInLogin() async throws {
        let signedOut = StubServer { _ in .empty(status: 401) }
        let backend = SupabaseAccountBackend(client: signedOut.makeClient(), linkClient: signedOut.makeClient(), appCheck: NoAppCheck())
        #expect(await backend.signedInLogin() == nil)
    }

    @Test(arguments: [nil, ""]) func aLoginAppleGaveNoEmailStillCreatesAnAccount(email: String?) async throws {
        let (backend, server) = try await signedInBackend(email: email) { _ in .empty(status: 201) }
        #expect(await backend.signedInLogin()?.email == nil)
        try await backend.createAccount(newAccount())
        #expect(server.requests(forPath: "/rest/v1/users").first?.body.contains(#""email":"""#) == true)
    }

    @Test func aTakenUsernameFailsCreation() async throws {
        let (backend, _) = try await signedInBackend { _ in Self.violation(of: "users_username_key") }
        await #expect(throws: AuthBackendError.usernameTaken) { try await backend.createAccount(newAccount()) }
    }

    @Test func anExistingEmailFailsCreation() async throws {
        let (backend, _) = try await signedInBackend { _ in Self.violation(of: "users_email_key") }
        await #expect(throws: AuthBackendError.emailAlreadyRegistered) {
            try await backend.createAccount(newAccount())
        }
    }

    @Test func otherInsertFailuresAreThrown() async throws {
        let (backend, _) = try await signedInBackend { _ in .json(#"{"message":"down"}"#, status: 500) }
        await #expect(throws: (any Error).self) { try await backend.createAccount(newAccount()) }
    }

    @Test func anAccountCanBeMadeWithoutAName() async throws {
        let (backend, server) = try await signedInBackend { _ in .empty(status: 201) }
        try await backend.createAccount(newAccount(names: .none))
        #expect(server.requests(forPath: "/rest/v1/users").first?.body.contains("name\":\"\"") == false)
        #expect(server.requests(forPath: "/rest/v1/users").first?.body.contains("full_name") == false)
    }

    @Test func aLinkCodeForAnEmailNobodyUsesSaysSo() async throws {
        let (backend, _) = try await signedInBackend { _ in
            .json(#"{"error_code":"otp_disabled","msg":"Signups not allowed for otp"}"#, status: 422)
        }
        await #expect(throws: AuthBackendError.noAccountWithEmail) { try await backend.sendLinkCode(email: "old@example.com") }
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
        let backend = SupabaseAccountBackend(client: client, linkClient: linkServer.makeClient(), appCheck: NoAppCheck())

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
        let backend = SupabaseAccountBackend(client: server.makeClient(), linkClient: server.makeClient(), appCheck: NoAppCheck())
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

/// Notes how many accounts had been asked for each time it was asked to prove the app.
private final class CountingAppCheck: AppCheck {
    private(set) var accountsWhenAsked: [Int] = []
    private let server: StubServer

    init(server: StubServer) {
        self.server = server
    }

    func confirm() async {
        accountsWhenAsked.append(server.requests(forPath: "/rest/v1/users").count)
    }
}
