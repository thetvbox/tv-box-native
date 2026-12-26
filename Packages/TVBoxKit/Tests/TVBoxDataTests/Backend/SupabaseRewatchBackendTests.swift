import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseRewatchBackendTests {
    private let userID = DataFixtures.userID

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseRewatchBackend, StubServer) {
        StubServer.backend(SupabaseRewatchBackend.init(client:), answering: handler)
    }

    private nonisolated func rewatchJSON(show: Int = 1) -> String {
        DataFixtures.json(base(show: show))
    }

    private nonisolated func base(show: Int) -> [String: Any] {
        [
            "id": UUID().uuidString, "user_id": userID.uuidString, "show_id": show, "show_name": "Show",
            "show_poster_path": NSNull(), "rewatched_at": DataFixtures.defaultDate
        ]
    }

    @Test func fetchingAShowReadsItsRewatches() async throws {
        let (backend, server) = makeBackend { _ in .json("[\(self.rewatchJSON())]") }
        let rows = try await backend.fetch(userID: userID, showID: 1)

        #expect(rows.count == 1)
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/show_rewatches")
        #expect(request.query.contains("show_id=eq.1"))
        #expect(request.query.contains("order=rewatched_at.desc"))
    }

    @Test func recentRewatchesAreTheMembersOwn() async throws {
        let (backend, server) = makeBackend { _ in .page([self.rewatchJSON()], total: 1) }
        let rows = try await backend.fetchRecent(userID: userID)

        #expect(rows.count == 1)
        #expect(server.requests.first?.query.contains("user_id=eq.\(userID.uuidString)") == true)
    }

    @Test func insertingPostsTheRewatchWithoutServerColumns() async throws {
        let (backend, server) = makeBackend { _ in .json(self.rewatchJSON(show: 2)) }
        let show = ShowRef(id: 2, name: "Show", posterPath: nil)
        let draft = ShowRewatch.draft(userID: userID, show: show, at: Date(timeIntervalSince1970: 0))
        let stored = try await backend.insert(draft)

        #expect(stored.showID == 2)
        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(!request.query.contains("on_conflict"))
        #expect(!request.body.contains(#""id":"#))
    }

    @Test func deletingTargetsTheRewatchById() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        let id = UUID()
        try await backend.delete(id: id)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("id=eq.\(id.uuidString)"))
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = makeBackend(StubServer.failure)
        await #expect(throws: (any Error).self) { try await backend.fetch(userID: userID, showID: 1) }
        await #expect(throws: (any Error).self) { try await backend.fetchRecent(userID: userID) }
        await #expect(throws: (any Error).self) { try await backend.delete(id: UUID()) }
    }
}
