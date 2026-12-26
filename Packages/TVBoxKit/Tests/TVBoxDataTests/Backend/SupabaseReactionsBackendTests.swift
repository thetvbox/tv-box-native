import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseReactionsBackendTests {
    private let userID = DataFixtures.userID
    private let adaID = UUID()

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseReactionsBackend, StubServer) {
        StubServer.backend(SupabaseReactionsBackend.init(client:), answering: handler)
    }

    private nonisolated func reactionJSON(emoji: String) -> String {
        DataFixtures.json([
            "event_user_id": adaID.uuidString, "event_key": "show-1", "user_id": userID.uuidString, "emoji": emoji
        ])
    }

    @Test func fetchingReadsEveryonesReactionsNewestFirst() async throws {
        let (backend, server) = makeBackend { _ in .page([self.reactionJSON(emoji: "🔥")], total: 1) }
        let rows = try await backend.fetchAll(limit: 50)

        #expect(rows == [ActivityReaction(target: ReactionTarget(userID: adaID, key: "show-1"), userID: userID, emoji: .fire)])
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/activity_reactions")
        #expect(request.decodedQuery.contains("order=created_at.desc.nullslast,id.asc.nullslast"))
    }

    @Test func reactingUpsertsOnePerMemberPerEntry() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 201) }
        try await backend.react(ActivityReaction(target: ReactionTarget(userID: adaID, key: "show-1"), userID: userID, emoji: .heart))

        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.decodedQuery.contains("on_conflict=event_user_id,event_key,user_id"))
        #expect(request.body.contains(#""event_key":"show-1""#))
        #expect(request.body.contains("❤️") || request.body.contains(#"\u2764"#))
    }

    @Test func takingBackDeletesOnlyTheMembersReaction() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.removeReaction(on: ReactionTarget(userID: adaID, key: "show-1"), userID: userID)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("event_user_id=eq.\(adaID.uuidString)"))
        #expect(request.query.contains("event_key=eq.show-1"))
        #expect(request.query.contains("user_id=eq.\(userID.uuidString)"))
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = makeBackend(StubServer.failure)
        await #expect(throws: (any Error).self) { try await backend.fetchAll(limit: 50) }
        let love = ActivityReaction(target: ReactionTarget(userID: adaID, key: "show-1"), userID: userID, emoji: .heart)
        await #expect(throws: (any Error).self) { try await backend.react(love) }
    }
}
