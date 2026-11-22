import Foundation
import Testing
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailLinksTests {
    @Test func theScoresLinkToTheShowsPagesOnceItLoads() async throws {
        let model = ShowDetailHarness().model()
        #expect(model.imdbURL == nil)
        #expect(model.rottenTomatoesURL == nil)

        await model.load()

        #expect(model.imdbURL?.absoluteString == "https://www.imdb.com/title/tt11280740")
        #expect(model.rottenTomatoesURL?.absoluteString == "https://www.rottentomatoes.com/search?search=Severance")
    }

    @Test func aShowWithNoImdbIDHasNoImdbLink() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { answers in
            answers.details[ShowDetailHarness.showID] = TmdbFixtures.showDetail(id: ShowDetailHarness.showID, name: "Pluribus", imdbID: nil)
        }
        let model = await harness.loadedModel()

        #expect(model.imdbURL == nil)
        #expect(model.rottenTomatoesURL?.absoluteString == "https://www.rottentomatoes.com/search?search=Pluribus")
    }
}
