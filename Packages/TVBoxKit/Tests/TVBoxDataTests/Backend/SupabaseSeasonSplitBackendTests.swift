import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseSeasonSplitBackendTests {
    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseSeasonSplitBackend, StubServer) {
        let server = StubServer(handler: handler)
        return (SupabaseSeasonSplitBackend(client: server.makeClient()), server)
    }

    @Test func fetchingAShowReadsItsSplitsInSeasonOrder() async throws {
        let (backend, server) = makeBackend { _ in .json(#"[{"tmdb_season":1,"part_sizes":[5,5]}]"#) }
        let splits = try await backend.fetch(showID: 7)

        #expect(splits == [SeasonSplit(tmdbSeason: 1, partSizes: [5, 5])])
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/season_splits")
        #expect(request.query.contains("show_id=eq.7"))
        #expect(request.decodedQuery.contains("order=tmdb_season"))
    }

    @Test func fetchingManyGroupsTheSplitsByShow() async throws {
        let rows = #"[{"show_id":1,"tmdb_season":1,"part_sizes":[5,5]},{"show_id":1,"tmdb_season":3,"part_sizes":[2,2]},"#
            + #"{"show_id":2,"tmdb_season":2,"part_sizes":[4,6]}]"#
        let (backend, server) = makeBackend { _ in .json(rows) }
        let splits = try await backend.fetch(showIDs: [1, 2, 3])

        #expect(splits[1]?.map(\.tmdbSeason) == [1, 3])
        #expect(splits[2] == [SeasonSplit(tmdbSeason: 2, partSizes: [4, 6])])
        #expect(splits[3] == nil)
        #expect(server.requests.first?.decodedQuery.contains("show_id=in.(1,2,3)") == true)
    }

    @Test func fetchingNoShowsMakesNoRequest() async throws {
        let (backend, server) = makeBackend { _ in .json("[]") }
        #expect(try await backend.fetch(showIDs: []).isEmpty)
        #expect(server.requests.isEmpty)
    }

    @Test func recordingCallsTheRenumberingFunction() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.record(showID: 7, splits: [SeasonSplit(tmdbSeason: 1, partSizes: [5, 5])])

        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.path == "/rest/v1/rpc/record_season_splits")
        #expect(request.body.contains(#""p_show_id":7"#))
        #expect(request.body.contains(#""part_sizes":[5,5]"#))
        #expect(request.body.contains(#""tmdb_season":1"#))
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = makeBackend { _ in .json(#"{"message":"nope"}"#, status: 500) }
        await #expect(throws: (any Error).self) { try await backend.fetch(showID: 7) }
        await #expect(throws: (any Error).self) { try await backend.record(showID: 7, splits: []) }
    }
}
