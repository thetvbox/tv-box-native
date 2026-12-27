import Foundation
import Testing
import TVBoxCore
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseShowRowBackendTests {
    private let userID = DataFixtures.userID

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseShowRowBackend<WatchlistItem>, StubServer) {
        StubServer.backend(SupabaseShowRowBackend<WatchlistItem>.init(client:), answering: handler)
    }

    private nonisolated func itemJSON(show: Int) -> String {
        DataFixtures.json(DataFixtures.watchlistFields(show: show))
    }

    @Test func fetchingReadsTheUsersRowsNewestFirst() async throws {
        let (backend, server) = makeBackend { _ in .page([DataFixtures.json(DataFixtures.watchlistFields(show: 1))], total: 1) }
        let rows = try await backend.fetch(userID: userID)

        #expect(rows.map(\.showID) == [1])
        let request = try #require(server.requests.first)
        #expect(request.method == "GET")
        #expect(request.path == "/rest/v1/watchlist")
        #expect(request.query.contains("user_id=eq.\(userID.uuidString)"))
        #expect(request.decodedQuery.contains("order=added_at.desc.nullslast,id.asc.nullslast"))
    }

    @Test func fetchingStopsAtTheRequestedLimit() async throws {
        let (backend, server) = makeBackend { _ in .page([DataFixtures.json(DataFixtures.watchlistFields(show: 1))], total: 50) }
        _ = try await backend.fetch(userID: userID, limit: 1)
        #expect(server.requests.count == 1)
    }

    @Test func fetchingOneReturnsTheMatchingRow() async throws {
        let (backend, server) = makeBackend { _ in .json("[\(self.itemJSON(show: 7))]") }
        let row = try await backend.fetchOne(userID: userID, showID: 7)

        #expect(row?.showID == 7)
        let query = try #require(server.requests.first?.query)
        #expect(query.contains("show_id=eq.7"))
        #expect(query.contains("user_id=eq."))
    }

    @Test func fetchingOneReturnsNilWhenThereIsNoRow() async throws {
        let (backend, _) = makeBackend { _ in .noRows }
        let row = try await backend.fetchOne(userID: userID, showID: 7)
        #expect(row == nil)
    }

    @Test func fetchingForShowsJoinsTheUsername() async throws {
        let (backend, server) = makeBackend { _ in
            .page([#"{"users":{"username":"grace"},"#.appending(String(self.itemJSON(show: 3).dropFirst()))], total: 1)
        }
        let rows = try await backend.fetchForShows(showIDs: [3, 4])

        #expect(rows.first?.username == "grace")
        #expect(rows.first?.row.showID == 3)
        let query = try #require(server.requests.first?.decodedQuery)
        #expect(query.contains("select=*,users(username)"))
        #expect(query.contains("show_id=in.(3,4)"))
    }

    @Test func someMembersRowsAreReadNewestFirst() async throws {
        let (backend, server) = makeBackend { _ in .page([self.itemJSON(show: 1), self.itemJSON(show: 2)], total: 2) }
        let rows = try await backend.fetch(ofMembers: [userID])

        #expect(rows.count == 2)
        #expect(server.requests.first?.decodedQuery.contains("user_id=in.(\(userID.uuidString))") == true)
        #expect(try await backend.fetch(ofMembers: []).isEmpty)
    }

    @Test func upsertingSendsOnlyClientColumnsAndReturnsTheStoredRow() async throws {
        let stored = DataFixtures.json(DataFixtures.watchlistFields(show: 9, name: "Stored"))
        let (backend, server) = makeBackend { _ in .json(stored) }
        let show = ShowRef(id: 9, name: "Draft", posterPath: nil)
        let draft = WatchlistItem.draft(userID: userID, show: show, at: Date(timeIntervalSince1970: 0))
        let result = try await backend.upsert(draft)

        #expect(result.showName == "Stored")
        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.decodedQuery.contains("on_conflict=user_id,show_id"))
        #expect(request.body.contains(#""show_name":"Draft""#))
        #expect(!request.body.contains(#""id":"#))
        #expect(!request.body.contains("created_at"))
    }

    @Test func hidingAShowSendsOnlyColumnsItsTableHas() async throws {
        let stored = DataFixtures.json([
            "id": UUID().uuidString, "user_id": userID.uuidString, "show_id": 4, "dismissed_at": DataFixtures.defaultDate
        ])
        let server = StubServer { _ in .json(stored) }
        let backend = SupabaseShowRowBackend<ShowDismissed>(client: server.makeClient())
        _ = try await backend.upsert(ShowDismissed.draft(userID: userID, showID: 4, at: Date(timeIntervalSince1970: 0)))

        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/show_watching_dismissed")
        #expect(!request.body.contains("show_poster_path"))
    }

    @Test func deletingTargetsTheUsersRowForTheShow() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.delete(userID: userID, showID: 5)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("show_id=eq.5"))
        #expect(request.query.contains("user_id=eq.\(userID.uuidString)"))
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = makeBackend(StubServer.failure)
        await #expect(throws: (any Error).self) { try await backend.fetch(userID: userID) }
    }

    @Test func anUnreadableRowSurfacesAsAnUnreadableResponse() async {
        let (backend, _) = makeBackend { _ in .page([#"{"nonsense":1}"#], total: 1) }
        await #expect(throws: DataError.unreadableResponse) { try await backend.fetch(userID: userID) }
    }

    @Test func rowsPastTheServersCapComeFromAFurtherPage() async throws {
        let cap = DataLimits.postgrestMaxRowsPerRequest, total = cap + 1
        let (backend, server) = makeBackend { request in
            let from = request.query.contains("offset=\(cap)") ? cap : 0
            return .page((from..<min(from + cap, total)).map { self.itemJSON(show: $0) }, from: from, total: total)
        }

        let rows = try await backend.fetch(userID: userID, limit: total)

        #expect(rows.map(\.showID) == Array(0..<total))
        #expect(server.requests.count == 2)
    }
}
