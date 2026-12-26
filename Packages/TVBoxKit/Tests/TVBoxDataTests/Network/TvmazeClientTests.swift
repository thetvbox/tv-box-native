import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct TvmazeClientTests {
    private func makeClient(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (TvmazeClient, StubServer) {
        let server = StubServer(handler: handler)
        let http = TestCache().client(session: server.session)
        return (TvmazeClient(http: http, baseURL: server.url), server)
    }

    private static let episodes = """
    [{"season":1,"number":1,"airdate":"2022-02-18"},\
    {"season":1,"number":2,"airdate":"2022-02-25"},\
    {"season":1,"number":null,"airdate":"2022-03-01"},\
    {"season":1,"number":3,"airdate":""},\
    {"season":1,"number":4,"airdate":null},\
    {"season":1,"number":1,"airdate":"2099-01-01"}]
    """

    @Test func readsCorrectedAirDatesByEpisode() async throws {
        let (client, server) = makeClient { request in
            request.path == "/lookup/shows" ? .json(#"{"id":42}"#) : .json(Self.episodes)
        }
        let dates = await client.correctedAirDates(imdbID: "tt1")

        #expect(dates == [EpisodeKey(season: 1, episode: 1): "2022-02-18", EpisodeKey(season: 1, episode: 2): "2022-02-25"])
        #expect(server.requests.map(\.path) == ["/lookup/shows", "/shows/42/episodes"])
        #expect(server.requests.first?.query.contains("imdb=tt1") == true)
    }

    @Test func aShowTvmazeDoesNotKnowHasNoCorrections() async {
        let (client, server) = makeClient { _ in .json("{}", status: 404) }
        #expect(await client.correctedAirDates(imdbID: "tt1").isEmpty)
        #expect(server.requests.count == 1)
    }

    @Test func aFailedLookupHasNoCorrections() async {
        let (client, _) = makeClient { _ in .json("{}", status: 500) }
        #expect(await client.correctedAirDates(imdbID: "tt1").isEmpty)
    }

    @Test func aFailedEpisodeListHasNoCorrections() async {
        let (client, _) = makeClient { request in
            request.path == "/lookup/shows" ? .json(#"{"id":42}"#) : .json("{}", status: 500)
        }
        #expect(await client.correctedAirDates(imdbID: "tt1").isEmpty)
    }

    @Test func withoutAnIDNothingIsRequested() async {
        let (client, server) = makeClient { _ in .json("{}") }
        #expect(await client.correctedAirDates(imdbID: nil).isEmpty)
        #expect(await client.correctedAirDates(imdbID: "").isEmpty)
        #expect(server.requests.isEmpty)
    }

    @Test func theDefaultInitialiserTargetsTheRealService() async {
        let server = StubServer(host: "api.tvmaze.com") { _ in .json("{}", status: 404) }

        _ = await TvmazeClient(http: TestCache().client(session: server.session)).correctedAirDates(imdbID: "tt1")

        #expect(server.requests.first?.path == "/lookup/shows")
    }

    @Test func aShowTvmazeDoesNotKnowIsNotLookedUpAgain() async {
        let (client, server) = makeClient { _ in .json("{}", status: 404) }
        _ = await client.correctedAirDates(imdbID: "tt1")
        _ = await client.correctedAirDates(imdbID: "tt1")
        #expect(server.requests.count == 1)
    }

    @Test func countsEpisodesPerRegularSeasonInOrder() async {
        let episodes = """
        [{"season":0,"number":1,"airdate":"2020-12-01"},{"season":2,"number":1,"airdate":"2023-10-05"},\
        {"season":1,"number":1,"airdate":"2021-01-08"},{"season":1,"number":2,"airdate":null},\
        {"season":1,"number":null,"airdate":"2021-01-20"},{"season":2,"number":2,"airdate":"2023-10-05"}]
        """
        let (client, _) = makeClient { request in
            request.path == "/lookup/shows" ? .json(#"{"id":42}"#) : .json(episodes)
        }
        #expect(await client.seasonSizes(imdbID: "tt1") == [2, 2])
    }

    @Test func aShowWithNoNumberedEpisodesHasNoSeasonSizes() async {
        let (client, _) = makeClient { request in
            request.path == "/lookup/shows" ? .json(#"{"id":42}"#) : .json(#"[{"season":0,"number":1,"airdate":null}]"#)
        }
        #expect(await client.seasonSizes(imdbID: "tt1") == nil)
    }

    @Test func seasonSizesAreNilWhenTvmazeCantHelp() async {
        let (missing, _) = makeClient { _ in .json("{}", status: 404) }
        #expect(await missing.seasonSizes(imdbID: "tt1") == nil)
        #expect(await missing.seasonSizes(imdbID: nil) == nil)
    }

    @Test func airDatesAndSeasonSizesShareOneCachedEpisodeList() async {
        let (client, server) = makeClient { request in
            request.path == "/lookup/shows" ? .json(#"{"id":42}"#) : .json(Self.episodes)
        }
        _ = await client.correctedAirDates(imdbID: "tt1")
        #expect(await client.seasonSizes(imdbID: "tt1") == [5])
        #expect(server.requests.count == 2)
    }
}
