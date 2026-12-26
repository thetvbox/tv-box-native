import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseSeasonRatingBackendTests {
    private let userID = DataFixtures.userID

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseSeasonRatingBackend, StubServer) {
        StubServer.backend(SupabaseSeasonRatingBackend.init(client:), answering: handler)
    }

    private nonisolated func ratingJSON(show: Int = 1, season: Int = 1) -> String {
        DataFixtures.json([
            "id": UUID().uuidString, "user_id": userID.uuidString, "show_id": show, "show_name": "Show", "show_poster_path": NSNull(),
            "season_number": season, "season_name": "Season \(season)", "rating": 4.5, "rated_at": DataFixtures.defaultDate
        ])
    }

    @Test func fetchingAMembersOwnReadsNewestFirst() async throws {
        let (backend, server) = makeBackend { _ in .page([self.ratingJSON()], total: 1) }
        let rows = try await backend.fetch(userID: userID)

        #expect(rows.count == 1)
        let query = try #require(server.requests.first?.decodedQuery)
        #expect(query.contains("user_id=eq."))
        #expect(query.contains("order=rated_at.desc.nullslast,id.asc.nullslast"))
    }

    @Test func fetchingForShowsJoinsUsernames() async throws {
        let (backend, server) = makeBackend { _ in .page([self.ratingJSON()], total: 1) }
        let rows = try await backend.fetchForShows(showIDs: [1, 2])

        #expect(rows.count == 1)
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/season_ratings")
        #expect(request.decodedQuery.contains("show_id=in.(1,2)"))
    }

    @Test func fetchingRecentForEveryonePagesNewestFirst() async throws {
        let (backend, server) = makeBackend { _ in .page([self.ratingJSON()], total: 1) }
        let rows = try await backend.fetchRecentAllUsers()

        #expect(rows.count == 1)
        #expect(server.requests.first?.decodedQuery.contains("order=rated_at.desc.nullslast,id.asc.nullslast") == true)
    }

    @Test func upsertingWritesOnTheSeasonKey() async throws {
        let (backend, server) = makeBackend { _ in .json(self.ratingJSON(season: 2)) }
        let show = ShowRef(id: 1, name: "Show", posterPath: nil)
        let draft = SeasonRating.draft(
            userID: userID, show: show, season: SeasonRef(number: 2, name: "Two"), rating: 4.5, at: Date(timeIntervalSince1970: 0)
        )
        let stored = try await backend.upsert(draft)

        #expect(stored.seasonNumber == 2)
        let request = try #require(server.requests.first)
        #expect(request.decodedQuery.contains("on_conflict=user_id,show_id,season_number"))
        #expect(request.body.contains(#""season_number":2"#))
    }

    @Test func deletingTargetsTheSeason() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.delete(userID: userID, showID: 1, seasonNumber: 3)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("season_number=eq.3"))
        #expect(request.query.contains("show_id=eq.1"))
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = makeBackend(StubServer.failure)
        await #expect(throws: (any Error).self) { try await backend.fetch(userID: userID) }
        await #expect(throws: (any Error).self) { try await backend.fetchForShows(showIDs: [1]) }
    }
}
