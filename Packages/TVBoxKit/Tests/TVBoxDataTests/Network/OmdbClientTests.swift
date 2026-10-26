import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct OmdbClientTests {
    private func makeClient(
        apiKey: String = "secret",
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (OmdbClient, StubServer) {
        let server = StubServer(handler: handler)
        let http = TestCache().client(session: server.session)
        return (OmdbClient(http: http, apiKey: apiKey, baseURL: server.url), server)
    }

    @Test func readsTheImdbAndRottenTomatoesScores() async throws {
        let body = #"{"Response":"True","imdbRating":"8.7","Ratings":[{"Source":"Rotten Tomatoes","Value":"97%"}]}"#
        let (client, server) = makeClient { _ in .json(body) }
        let ratings = await client.externalRatings(imdbID: "tt1")

        #expect(ratings == ExternalRatings(imdbRating: 8.7, rottenTomatoesScore: 97))
        let query = try #require(server.requests.first?.query)
        #expect(query.contains("apikey=secret"))
        #expect(query.contains("i=tt1"))
    }

    @Test func aMissingImdbScoreStillReturnsTomatoes() async {
        let body = #"{"Response":"True","imdbRating":"N/A","Ratings":[{"Source":"Rotten Tomatoes","Value":"80%"}]}"#
        let (client, _) = makeClient { _ in .json(body) }
        #expect(await client.externalRatings(imdbID: "tt1") == ExternalRatings(imdbRating: nil, rottenTomatoesScore: 80))
    }

    @Test func aMissingTomatoScoreStillReturnsImdb() async {
        let body = #"{"Response":"True","imdbRating":"7.1","Ratings":[{"Source":"Metacritic","Value":"70/100"}]}"#
        let (client, _) = makeClient { _ in .json(body) }
        #expect(await client.externalRatings(imdbID: "tt1") == ExternalRatings(imdbRating: 7.1, rottenTomatoesScore: nil))
    }

    @Test func noScoresAtAllIsNil() async {
        let body = #"{"Response":"True","imdbRating":"N/A"}"#
        let (client, _) = makeClient { _ in .json(body) }
        #expect(await client.externalRatings(imdbID: "tt1") == nil)
    }

    @Test func anUnsuccessfulResponseIsNil() async {
        let (client, _) = makeClient { _ in .json(#"{"Response":"False","Error":"Incorrect IMDb ID."}"#) }
        #expect(await client.externalRatings(imdbID: "tt1") == nil)
    }

    @Test func aFailedRequestIsNil() async {
        let (client, _) = makeClient { _ in .json("{}", status: 500) }
        #expect(await client.externalRatings(imdbID: "tt1") == nil)
    }

    @Test func withoutAKeyOrAnIDNothingIsRequested() async {
        let (keyless, keylessServer) = makeClient(apiKey: "") { _ in .json("{}") }
        #expect(await keyless.externalRatings(imdbID: "tt1") == nil)

        let (client, server) = makeClient { _ in .json("{}") }
        #expect(await client.externalRatings(imdbID: nil) == nil)
        #expect(await client.externalRatings(imdbID: "") == nil)

        #expect(keylessServer.requests.isEmpty)
        #expect(server.requests.isEmpty)
    }

    @Test func theDefaultInitialiserSendsTheKeyWithEachRequest() async {
        let server = StubServer(host: "www.omdbapi.com") { _ in .json(#"{"Response":"False"}"#) }
        let client = OmdbClient(http: TestCache().client(session: server.session), apiKey: "secret")

        _ = await client.externalRatings(imdbID: "tt1")

        #expect(server.requests.first?.query.contains("apikey=secret") == true)
    }
}
