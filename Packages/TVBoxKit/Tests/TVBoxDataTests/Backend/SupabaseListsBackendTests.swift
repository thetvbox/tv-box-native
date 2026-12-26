import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseListsBackendTests {
    private let userID = DataFixtures.userID
    private let listID = UUID()

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseListsBackend, StubServer) {
        StubServer.backend(SupabaseListsBackend.init(client:), answering: handler)
    }

    private nonisolated func listJSON(counts: String?) -> String {
        var fields = DataFixtures.listFields(id: listID)
        if let counts { fields["show_list_items"] = [["count": Int(counts) ?? 0]] }
        return DataFixtures.json(fields)
    }

    @Test func fetchingListsReadsTheItemCountsAndTheNewestFourPostersForTheCover() async throws {
        let covers = (1...5).map { #"{"list_id":"\#(listID.uuidString)","show_poster_path":"/\#($0).jpg"}"# }
        let (backend, server) = makeBackend { request in
            request.path == "/rest/v1/show_lists"
                ? .json("[\(self.listJSON(counts: "3")),\(self.listJSON(counts: nil))]")
                : .json("[\(covers.joined(separator: ","))]")
        }
        let lists = try await backend.fetchLists(userID: userID)

        #expect(lists.map(\.itemCount) == [3, 0])
        #expect(lists.first?.coverPosterPaths == ["/1.jpg", "/2.jpg", "/3.jpg", "/4.jpg"])
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/show_lists")
        #expect(request.query.contains("user_id=eq.\(userID.uuidString)"))
        #expect(request.query.contains("order=updated_at.desc"))
        let coverRequest = try #require(server.requests.last)
        #expect(coverRequest.path == "/rest/v1/show_list_items")
        #expect(coverRequest.decodedQuery.contains("list_id=in.(\(listID.uuidString)"))
        #expect(coverRequest.decodedQuery.contains("order=position.asc.nullsfirst,added_at.desc"))
    }

    @Test func aListTheSharedCoverReadCutShortIsReadAlone() async throws {
        let quiet = UUID()
        var quietFields = DataFixtures.listFields(id: quiet)
        quietFields["show_list_items"] = [["count": 2]]
        let quietJSON = DataFixtures.json(quietFields)
        let busy = #"{"list_id":"\#(listID.uuidString)","show_poster_path":"/busy.jpg"}"#
        let full = Array(repeating: busy, count: DataLimits.postgrestMaxRowsPerRequest)
        let alone = [#"{"list_id":"\#(quiet.uuidString)","show_poster_path":"/quiet.jpg"}"#]
        let (backend, server) = makeBackend { request in
            if request.path == "/rest/v1/show_lists" { return .json("[\(self.listJSON(counts: "3")),\(quietJSON)]") }
            let rows = request.query.contains("limit=\(DataLimits.listCoverCount)") ? alone : full
            return .json("[\(rows.joined(separator: ","))]")
        }

        let lists = try await backend.fetchLists(userID: userID)

        #expect(lists.last?.coverPosterPaths == ["/quiet.jpg"])
        #expect(lists.first?.coverPosterPaths.count == DataLimits.listCoverCount)
        #expect(server.requests.count == 3)
    }

    @Test func aListWithoutPostersHasAnEmptyCover() async throws {
        let (backend, _) = makeBackend { request in
            request.path == "/rest/v1/show_lists" ? .json("[\(self.listJSON(counts: "0"))]") : .json("[]")
        }
        let lists = try await backend.fetchLists(userID: userID)
        #expect(lists.map(\.coverPosterPaths) == [[]])
    }

    @Test func noListsNeedNoCoverRequest() async throws {
        let (backend, server) = makeBackend { _ in .json("[]") }
        let lists = try await backend.fetchLists(userID: userID)

        #expect(lists.isEmpty)
        #expect(server.requests.count == 1)
    }

    @Test func fetchingOneListReturnsItOrNil() async throws {
        let (found, _) = makeBackend { _ in .json("[\(self.listJSON(counts: nil))]") }
        #expect(try await found.fetchList(id: listID)?.id == listID)

        let (missing, _) = makeBackend { _ in .noRows }
        #expect(try await missing.fetchList(id: listID) == nil)
    }

    @Test func fetchingItemsReadsTheListsShowsNewestFirst() async throws {
        let item = DataFixtures.json(DataFixtures.listItemFields(list: listID, show: 5))
        let (backend, server) = makeBackend { _ in .json("[\(item)]") }
        let items = try await backend.fetchItems(listID: listID)

        #expect(items.map(\.showID) == [5])
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/show_list_items")
        #expect(request.query.contains("list_id=eq.\(listID.uuidString)"))
        #expect(request.decodedQuery.contains("order=position.asc.nullsfirst,added_at.desc"))
    }

    @Test func reorderingSendsTheShowsInOrderInOneCall() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.reorderShows(listID: listID, showIDs: [3, 1, 2])

        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/rpc/reorder_list_items")
        #expect(request.body.contains(#""p_show_ids":[3,1,2]"#))
        #expect(request.body.lowercased().contains(listID.uuidString.lowercased()))
    }

    @Test func membershipFiltersByTheListOwner() async throws {
        let (backend, server) = makeBackend { _ in .json(#"[{"list_id":"\#(self.listID.uuidString)"}]"#) }
        let membership = try await backend.fetchMembership(userID: userID, showID: 5)

        #expect(membership == [listID])
        let query = try #require(server.requests.first?.decodedQuery)
        #expect(query.contains("show_id=eq.5"))
        #expect(query.contains("show_lists.user_id=eq.\(userID.uuidString)"))
        #expect(query.contains("show_lists!inner"))
    }

    @Test func creatingAListPostsItsNameAndOwner() async throws {
        let (backend, server) = makeBackend { _ in .json(self.listJSON(counts: nil)) }
        let list = try await backend.createList(userID: userID, name: "Favourites")

        #expect(list.id == listID)
        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.body.contains(#""name":"Favourites""#))
        #expect(request.body.contains(#""user_id":"#))
    }

    @Test func deletingAListTargetsItById() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.deleteList(id: listID)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("id=eq.\(listID.uuidString)"))
    }

    @Test func addingAShowUpsertsOnTheListAndShow() async throws {
        let stored = DataFixtures.json(DataFixtures.listItemFields(list: listID, show: 5))
        let (backend, server) = makeBackend { _ in .json(stored) }
        let show = ShowRef(id: 5, name: "Show", posterPath: nil)
        let draft = ShowListItem.draft(listID: listID, show: show, at: Date(timeIntervalSince1970: 0))
        let item = try await backend.addShow(draft)

        #expect(item.showID == 5)
        let request = try #require(server.requests.first)
        #expect(request.decodedQuery.contains("on_conflict=list_id,show_id"))
        #expect(!request.body.contains(#""id":"#))
    }

    @Test func removingAShowTargetsTheListAndShow() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.removeShow(listID: listID, showID: 5)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("list_id=eq.\(listID.uuidString)"))
        #expect(request.query.contains("show_id=eq.5"))
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = makeBackend(StubServer.failure)
        await #expect(throws: (any Error).self) { try await backend.fetchLists(userID: userID) }
        await #expect(throws: (any Error).self) { try await backend.createList(userID: userID, name: "Favourites") }
        await #expect(throws: (any Error).self) { try await backend.deleteList(id: listID) }
    }
}
