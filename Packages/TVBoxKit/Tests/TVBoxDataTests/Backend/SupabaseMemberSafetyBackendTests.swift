import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseMemberSafetyBackendTests {
    private let userID = DataFixtures.userID
    private let otherID = DataFixtures.otherUserID

    @Test func blockedMembersAreReadForTheBlocker() async throws {
        let server = StubServer { _ in .json(#"[{"blocked_id":"\#(self.otherID.uuidString)"}]"#) }
        let backend = SupabaseMemberSafetyBackend(client: server.makeClient())

        let blocked = try await backend.fetchBlocked(by: userID)

        #expect(blocked == [otherID])
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/blocks")
        #expect(request.query.contains("blocker_id=eq.\(userID.uuidString)"))
    }

    @Test func blockingPostsBothMembers() async throws {
        let server = StubServer { _ in .empty(status: 201) }
        let backend = SupabaseMemberSafetyBackend(client: server.makeClient())

        try await backend.block(otherID, by: userID)

        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.body.contains(userID.uuidString))
        #expect(request.body.contains(otherID.uuidString))
    }

    @Test func unblockingDeletesThatOneBlock() async throws {
        let server = StubServer { _ in .empty(status: 204) }
        let backend = SupabaseMemberSafetyBackend(client: server.makeClient())

        try await backend.unblock(otherID, by: userID)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("blocker_id=eq.\(userID.uuidString)"))
        #expect(request.query.contains("blocked_id=eq.\(otherID.uuidString)"))
    }

    @Test func aReportSendsTheMemberReasonAndDetailsButNotTheReporter() async throws {
        let server = StubServer { _ in .empty(status: 201) }
        let backend = SupabaseMemberSafetyBackend(client: server.makeClient())

        try await backend.report(otherID, reason: .harassment, details: "Rude list names")

        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/member_reports")
        #expect(request.body.contains(otherID.uuidString))
        #expect(request.body.contains("harassment"))
        #expect(request.body.contains("Rude list names"))
        #expect(!request.body.contains(userID.uuidString))
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = StubServer.backend(SupabaseMemberSafetyBackend.init(client:), answering: StubServer.failure)
        await #expect(throws: (any Error).self) { try await backend.fetchBlocked(by: userID) }
        await #expect(throws: (any Error).self) { try await backend.block(otherID, by: userID) }
        await #expect(throws: (any Error).self) { try await backend.unblock(otherID, by: userID) }
    }
}
