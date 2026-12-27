import Foundation
import Testing
@testable import TVBoxNotifications
import TVBoxTestSupport

@MainActor
struct SupabaseNotificationsBackendTests {
    private let userID = UUID()

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseNotificationsBackend, StubServer) {
        StubServer.backend(SupabaseNotificationsBackend.init(client:), answering: handler)
    }

    private nonisolated static func row(kind: String = "show_rated") -> String {
        """
        {"id":"\(UUID().uuidString)","user_id":"\(UUID().uuidString)","actor_id":"\(UUID().uuidString)",\
        "actor_username":"ada","type":"\(kind)","show_id":1,"show_name":"Severance","show_poster_path":null,\
        "rating":4.5,"episode_count":null,"created_at":"2026-11-01T12:00:00.123456+00:00","seen_at":null}
        """
    }

    @Test func theListIsTheNewestNotificationsUpToTheLimit() async throws {
        let (backend, server) = makeBackend { _ in .json("[\(Self.row()),\(Self.row(kind: "follow"))]") }
        let items = try await backend.fetchRecent(userID: userID, limit: 30)

        #expect(items.map(\.kind) == [.showRated, .follow])
        #expect(items.first?.rating == 4.5)
        #expect(items.first?.seenAt == nil)
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/notifications")
        #expect(request.query.contains("user_id=eq."))
        #expect(request.decodedQuery.contains("order=created_at.desc"))
        #expect(request.query.contains("limit=30"))
    }

    @Test func aKindThisVersionDoesNotKnowIsLeftOutAndTheRestStillShow() async throws {
        let (backend, _) = makeBackend { _ in .json("[\(Self.row(kind: "something_newer")),\(Self.row())]") }
        #expect(try await backend.fetchRecent(userID: userID, limit: 30).map(\.kind) == [.showRated])
    }

    @Test func theUnseenCountComesFromTheCountHeader() async throws {
        let (backend, server) = makeBackend { _ in .page([], total: 5) }
        #expect(try await backend.unseenCount(userID: userID) == 5)
        #expect(server.requests.first?.query.contains("seen_at=is.null") == true)
    }

    @Test func aMissingCountIsZero() async throws {
        let (backend, _) = makeBackend { _ in .json("[]") }
        #expect(try await backend.unseenCount(userID: userID) == 0)
    }

    @Test func markingSeenStampsOnlyUnseenRows() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.markAllSeen(userID: userID, at: Date(timeIntervalSince1970: 0))

        let request = try #require(server.requests.first)
        #expect(request.method == "PATCH")
        #expect(request.query.contains("seen_at=is.null"))
        #expect(request.body.contains("seen_at"))
    }

    @Test func clearingRemovesOnlyRowsSeenBeforeTheCutoff() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.deleteSeen(userID: userID, before: Date(timeIntervalSince1970: 0))

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("seen_at=not.is.null"))
        #expect(request.decodedQuery.contains("seen_at=lt.1970-01-01T00:00:00Z"))
    }

    @Test func deletingRemovesTheChosenRowsOfTheMember() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        let id = UUID()
        try await backend.delete(userID: userID, ids: [id])

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("user_id=eq."))
        #expect(request.decodedQuery.lowercased().contains("id=in.(\(id.uuidString.lowercased()))"))
    }

    @Test func clearingAllRemovesEveryRowOfTheMember() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.deleteAll(userID: userID)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("user_id=eq."))
        #expect(!request.query.contains("seen_at"))
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = makeBackend(StubServer.failure)
        await #expect(throws: (any Error).self) { try await backend.fetchRecent(userID: userID, limit: 1) }
        await #expect(throws: (any Error).self) { try await backend.unseenCount(userID: userID) }
    }
}
