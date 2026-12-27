import Foundation
import Testing
import TVBoxCore
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseWatchedBackendTests {
    private let userID = DataFixtures.userID

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseWatchedBackend, StubServer) {
        StubServer.backend(SupabaseWatchedBackend.init(client:), answering: handler)
    }

    private nonisolated func episodeJSON(show: Int = 1, season: Int = 1, episode: Int = 1) -> String {
        DataFixtures.json(DataFixtures.episodeFields(show: show, season: season, episode: episode))
    }

    @Test func fetchingAShowReadsItsEpisodesNewestFirst() async throws {
        let (backend, server) = makeBackend { _ in .page([self.episodeJSON()], total: 1) }
        let rows = try await backend.fetch(userID: userID, showID: 1)

        #expect(rows.count == 1)
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/episode_watched")
        #expect(request.query.contains("show_id=eq.1"))
        #expect(request.decodedQuery.contains("order=watched_at.desc.nullslast,season_number.desc.nullslast,episode_number.desc.nullslast"))
    }

    @Test func aLongLibraryIsReadInAFewRequests() async throws {
        let (backend, server) = makeBackend { _ in .page([self.episodeJSON()], total: 1) }

        _ = try await backend.fetch(userID: userID, showIDs: Array(1...(2 * DataLimits.showsPerRequest + 1)), limit: 10)

        #expect(server.requests.count == 3)
    }

    @Test func everyonesWatchOfOneEpisodeComesWithTheirUsernames() async throws {
        let (backend, server) = makeBackend { _ in
            .json(#"[{"users":{"username":"grace"},"#.appending(String(self.episodeJSON(show: 3, season: 2, episode: 4).dropFirst())) + "]")
        }
        let rows = try await backend.fetchEpisodeAllUsers(showID: 3, episode: EpisodeKey(season: 2, episode: 4))

        #expect(rows.first?.username == "grace")
        #expect(rows.first?.row.key == EpisodeKey(season: 2, episode: 4))
        let query = try #require(server.requests.first?.decodedQuery)
        #expect(query.contains("select=*,users(username)"))
        #expect(query.contains("show_id=eq.3"))
        #expect(query.contains("season_number=eq.2"))
        #expect(query.contains("episode_number=eq.4"))
        #expect(!query.contains("user_id=eq."))
    }

    @Test func fetchingRecentCanLeaveOutUndatedEpisodes() async throws {
        let (backend, server) = makeBackend { _ in .page([self.episodeJSON()], total: 1) }
        _ = try await backend.fetchRecent(userID: userID, datedOnly: true)
        #expect(server.requests.first?.query.contains("watched_at_unknown=eq.false") == true)
    }

    @Test func fetchingRecentCanIncludeUndatedEpisodes() async throws {
        let (backend, server) = makeBackend { _ in .page([self.episodeJSON()], total: 1) }
        _ = try await backend.fetchRecent(userID: userID)
        #expect(server.requests.first?.query.contains("watched_at_unknown") == false)
    }

    @Test func someMembersShowTotalsAreReadInAStableOrder() async throws {
        let summary = DataFixtures.json([
            "user_id": userID.uuidString, "show_id": 1, "show_name": "Show", "show_poster_path": NSNull(), "watched_count": 3,
            "total_episodes": 10, "last_watched_at": DataFixtures.defaultDate, "last_watched_at_unknown": false, "runtime_minutes_sum": 120
        ])
        let (backend, server) = makeBackend { _ in .page([summary], total: 1) }
        let summaries = try await backend.fetchShowSummaries(ofMembers: [userID])

        #expect(summaries.map(\.showID) == [1])
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/episode_watched_show_summary")
        #expect(request.decodedQuery.contains("user_id=in.(\(userID.uuidString))"))
        #expect(request.decodedQuery.contains("order=user_id.asc.nullslast,show_id.asc.nullslast"))
    }

    @Test func upsertingEpisodesSendsTheBatchOnTheEpisodeKey() async throws {
        let (backend, server) = makeBackend { _ in .json("[\(self.episodeJSON(episode: 1)),\(self.episodeJSON(episode: 2))]") }
        let drafts = [
            DataFixtures.episode(show: 1, episode: 1),
            DataFixtures.episode(show: 1, episode: 2)
        ]
        let stored = try await backend.upsert(drafts)

        #expect(stored.count == 2)
        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.decodedQuery.contains("on_conflict=user_id,show_id,season_number,episode_number"))
        #expect(request.body.contains(#""episode_number":2"#))
    }

    @Test func upsertingNothingMakesNoRequest() async throws {
        let (backend, server) = makeBackend { _ in .json("[]") }
        let stored = try await backend.upsert([])

        #expect(stored.isEmpty)
        #expect(server.requests.isEmpty)
    }

    @Test func deletingMatchesEachSeasonAndEpisodePair() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        let episodes = [EpisodeKey(season: 1, episode: 2), EpisodeKey(season: 2, episode: 3)]
        try await backend.delete(userID: userID, showID: 4, episodes: episodes)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("show_id=eq.4"))
        #expect(request.decodedQuery.contains("and(season_number.eq.1,episode_number.eq.2)"))
        #expect(request.decodedQuery.contains("and(season_number.eq.2,episode_number.eq.3)"))
    }

    @Test func deletingNothingMakesNoRequest() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.delete(userID: userID, showID: 4, episodes: [])
        #expect(server.requests.isEmpty)
    }

    @Test func showSummariesReadTheSummaryView() async throws {
        let summary = DataFixtures.json([
            "user_id": userID.uuidString, "show_id": 1, "show_name": "Show", "show_poster_path": NSNull(), "watched_count": 3,
            "total_episodes": 10, "last_watched_at": DataFixtures.defaultDate, "last_watched_at_unknown": false, "runtime_minutes_sum": 120
        ])
        let (backend, server) = makeBackend { _ in .json("[\(summary)]") }
        let summaries = try await backend.fetchShowSummaries(userID: userID)

        #expect(summaries.first?.watchedCount == 3)
        #expect(server.requests.first?.path == "/rest/v1/episode_watched_show_summary")
    }

    @Test func undatedSummariesReadTheUndatedView() async throws {
        let summary = DataFixtures.json([
            "user_id": userID.uuidString, "show_id": 1, "show_name": "Show", "show_poster_path": NSNull(), "episode_count": 2,
            "seasons": [1], "sole_season_number": NSNull(), "sole_episode_number": NSNull(), "added_at": DataFixtures.defaultDate
        ])
        let (backend, server) = makeBackend { _ in .json("[\(summary)]") }
        let summaries = try await backend.fetchUndatedSummaries(userID: userID)

        #expect(summaries.first?.episodeCount == 2)
        #expect(server.requests.first?.path == "/rest/v1/episode_watched_undated_summary")
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = makeBackend(StubServer.failure)
        await #expect(throws: (any Error).self) { try await backend.fetch(userID: userID, showID: 1) }
    }

    @Test func upsertedRowsSendEmptyOptionalsAsNullAndLeaveOutServerColumns() async throws {
        let (backend, server) = makeBackend { _ in .json("[\(self.episodeJSON())]") }
        let draft = DataFixtures.episode(show: 1, episode: 1, runtime: nil, total: nil)

        _ = try await backend.upsert([draft])

        let request = try #require(server.requests.first)
        #expect(request.decodedQuery.contains("columns="))
        #expect(request.body.contains(#""runtime_minutes":null"#))
        #expect(request.body.contains(#""show_total_episodes":null"#))
        #expect(!request.body.contains(#""id":"#))
        #expect(!request.body.contains(#""created_at":"#))
    }

    @Test func aLongListOfEpisodesIsDeletedInBatches() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        let episodes = (1 ... 120).map { EpisodeKey(season: 1, episode: $0) }

        try await backend.delete(userID: userID, showID: 4, episodes: episodes)

        let requests = server.requests.filter { $0.method == "DELETE" }
        #expect(requests.count == 3)
        #expect(requests.last?.decodedQuery.contains("and(season_number.eq.1,episode_number.eq.120)") == true)
        #expect(requests.first?.decodedQuery.contains("episode_number.eq.51)") == false)
    }

    @Test func importingSendsTheHistoryInBatchesAndAddsUpWhatWasNew() async throws {
        let (backend, server) = makeBackend { _ in .json("7") }
        let rows = (1 ... 501).map { DataFixtures.episode(show: 1, episode: $0) }

        let added = try await backend.importEpisodes(rows)

        #expect(added == 14)
        #expect(server.requests.map(\.path) == Array(repeating: "/rest/v1/rpc/import_watched_episodes", count: 2))
        let first = try #require(server.requests.first?.body)
        #expect(first.contains(#""p_rows":[{"#))
        #expect(!first.contains(#""id":"#))
        #expect(server.requests.last?.body.contains(#""episode_number":501"#) == true)
    }

    @Test func severalShowsEpisodesAreReadInOneRequest() async throws {
        let (backend, server) = makeBackend { _ in .page([self.episodeJSON(show: 1), self.episodeJSON(show: 2)], total: 2) }

        let rows = try await backend.fetch(userID: userID, showIDs: [1, 2])

        #expect(rows.map(\.showID) == [1, 2])
        #expect(server.requests.count == 1)
        #expect(server.requests.first?.decodedQuery.contains("show_id=in.(1,2)") == true)
    }
}
