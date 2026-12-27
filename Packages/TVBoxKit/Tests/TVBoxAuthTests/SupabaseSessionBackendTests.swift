import Foundation
import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct SupabaseSessionBackendTests {
    private let currentUserRPC = "/rest/v1/rpc/current_app_user_id"
    private let claimRPC = "/rest/v1/rpc/claim_account_by_email"

    private func signedInBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) async throws -> SupabaseSessionBackend {
        let (_, client) = try await StubServer.signedIn(handler: handler)
        return SupabaseSessionBackend(client: client)
    }

    @Test func noStoredSessionMeansSignedOut() async throws {
        let server = StubServer { _ in .empty(status: 500) }
        let backend = SupabaseSessionBackend(client: server.makeClient())
        #expect(try await backend.resolveAccount() == .signedOut)
        #expect(server.requests.isEmpty)
    }

    @Test func aLinkedSessionResolvesToItsAccount() async throws {
        let backend = try await signedInBackend { request in
            switch request.path {
            case claimRPC: .json("null")
            case currentUserRPC: .json(StubJSON.userIDValue())
            default: .json(StubJSON.appUser())
            }
        }
        guard case .account(let user) = try await backend.resolveAccount() else {
            Issue.record("Expected an account")
            return
        }
        #expect(user.username == "ada")
        #expect(user.id == StubJSON.userID)
    }

    @Test func anUnlinkedSessionClaimsTheAccountMatchingItsEmailFirst() async throws {
        let (server, client) = try await StubServer.signedIn { request in
            switch request.path {
            case currentUserRPC: .json("null")
            case claimRPC: .json(StubJSON.userIDValue())
            default: .json(StubJSON.appUser())
            }
        }
        guard case .account(let user) = try await SupabaseSessionBackend(client: client).resolveAccount() else {
            Issue.record("Expected a claimed account")
            return
        }
        #expect(user.id == StubJSON.userID)
        #expect(!server.requests.contains { $0.path == currentUserRPC })
    }

    @Test func aSessionWithNoMatchingAccountNeedsOne() async throws {
        let backend = try await signedInBackend { _ in .json("null") }
        #expect(try await backend.resolveAccount() == .needsAccount)
    }

    @Test func aFailedLookupIsThrownNotTreatedAsNoAccount() async throws {
        let backend = try await signedInBackend { _ in .json(#"{"message":"down"}"#, status: 500) }
        await #expect(throws: (any Error).self) { try await backend.resolveAccount() }
    }

    @Test func signingOutEndsTheSession() async throws {
        let (server, client) = try await StubServer.signedIn { _ in .empty(status: 204) }
        try await SupabaseSessionBackend(client: client).signOut()
        #expect(server.requests.last?.path == "/auth/v1/logout")
        #expect(server.requests.last?.query.contains("scope=local") == true)
    }
}
