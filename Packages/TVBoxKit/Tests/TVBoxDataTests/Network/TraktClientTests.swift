import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct TraktClientTests {
    private func makeClient(
        clientID: String = "client",
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (TraktClient, StubServer) {
        let server = StubServer(handler: handler)
        return (TraktClient(http: TestCache().client(session: server.session), clientID: clientID, baseURL: server.url), server)
    }

    @Test func readsEverySitesScoresAndTheShowsPage() async throws {
        let (client, server) = makeClient { _ in
            .json(#"""
            {"imdb":{"rating":6.8,"votes":9},"rotten_tomatoes":{"rating":67,"state":"fresh","user_rating":48.4,"user_state":"spilled",
            "link":"https://www.rottentomatoes.com/tv/emily_in_paris"}}
            """#)
        }

        let scores = await client.scores(imdbID: "tt8962124")
        _ = await client.scores(imdbID: "tt8962124")

        #expect(scores == ExternalRatings(
            imdbRating: 6.8, rottenTomatoesScore: 67, audienceScore: 48,
            rottenTomatoesPage: URL(string: "https://www.rottentomatoes.com/tv/emily_in_paris")
        ))
        let request = try #require(server.requests.first)
        #expect(server.requests.count == 1)
        #expect(request.path == "/shows/tt8962124/ratings")
        #expect(request.query == "extended=all")
    }

    @Test(arguments: [
        #"{"imdb":{"rating":0},"rotten_tomatoes":{"rating":null,"state":"unrated","user_rating":0,"user_state":"unrated","link":null}}"#,
        #"{"imdb":null,"rotten_tomatoes":{"rating":0,"state":"unrated","link":"https://example.com/tv/other"}}"#,
        #"{"rotten_tomatoes":{"link":"http://www.rottentomatoes.com/tv/insecure"}}"#,
        "{}"
    ])
    func aShowNobodyHasRatedYetHasNoScores(_ body: String) async {
        let (client, _) = makeClient { _ in .json(body) }
        #expect(await client.scores(imdbID: "tt1") == ExternalRatings())
    }

    @Test func aFailureOrNoKeyOrNoIDHasNone() async {
        let (client, server) = makeClient { _ in .json("{}", status: 500) }
        let (keyless, keylessServer) = makeClient(clientID: "") { _ in .json("{}") }

        #expect(await client.scores(imdbID: nil) == nil)
        #expect(await client.scores(imdbID: "") == nil)
        #expect(server.requests.isEmpty)
        #expect(await client.scores(imdbID: "tt1") == nil)
        #expect(await keyless.scores(imdbID: "tt1") == nil)
        #expect(keylessServer.requests.isEmpty)
        #expect(await TraktClient(http: TestCache().client(session: server.session), clientID: "").scores(imdbID: "tt1") == nil)
    }
}
