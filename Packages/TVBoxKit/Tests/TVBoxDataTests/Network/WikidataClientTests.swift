import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct WikidataClientTests {
    private func makeClient(_ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse) -> (WikidataClient, StubServer) {
        let server = StubServer(handler: handler)
        return (WikidataClient(http: TestCache().client(session: server.session), baseURL: server.url), server)
    }

    private static func claims(_ values: [String]) -> String {
        let claims = values.map { #"{"mainsnak":{"datavalue":{"value":"\#($0)","type":"string"}}}"# }
        return #"{"claims":{"P1258":[\#(claims.joined(separator: ","))]}}"#
    }

    @Test func aShowsOwnPageIsFoundOnceAndRemembered() async throws {
        let (client, server) = makeClient { _ in .json(Self.claims(["m/some_movie", "tv/severance"])) }

        let page = await client.page(wikidataID: "Q101096725")
        _ = await client.page(wikidataID: "Q101096725")

        #expect(page?.absoluteString == "https://www.rottentomatoes.com/tv/severance")
        #expect(server.requests.count == 1)
        let query = try #require(server.requests.first?.query)
        #expect(query.contains("entity=Q101096725"))
        #expect(query.contains("property=P1258"))
    }

    @Test(arguments: [#"{"claims":[]}"#, #"{"claims":{"P1258":[{"mainsnak":{}}]}}"#, #"{"claims":{}}"#])
    func aShowWithNoPageStatedHasNone(_ body: String) async {
        let (client, _) = makeClient { _ in .json(body) }

        #expect(await client.page(wikidataID: "Q1") == nil)
    }

    @Test func aShowWikidataDoesNotKnowOrAFailureHasNone() async {
        let (client, server) = makeClient { _ in .json("{}", status: 500) }

        #expect(await client.page(wikidataID: nil) == nil)
        #expect(await client.page(wikidataID: "") == nil)
        #expect(server.requests.isEmpty)
        #expect(await client.page(wikidataID: "Q1") == nil)
        #expect(await WikidataClient(http: TestCache().client(session: server.session)).page(wikidataID: nil) == nil)
    }
}
