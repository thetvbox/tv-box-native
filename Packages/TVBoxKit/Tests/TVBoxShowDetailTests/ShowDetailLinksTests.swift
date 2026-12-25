import Foundation
import Testing
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailLinksTests {
    private let page = URL(string: "https://www.rottentomatoes.com/tv/severance")

    @Test func theScoresLinkToTheShowsPagesOnceItLoads() async {
        let model = ShowDetailHarness(scores: ExternalRatings(rottenTomatoesPage: page)).model()
        #expect(model.imdbURL == nil)
        #expect(model.rottenTomatoesURL == nil)

        await model.load()

        #expect(model.imdbURL?.absoluteString == "https://www.imdb.com/title/tt11280740")
        #expect(model.rottenTomatoesURL == page)
    }

    @Test func aShowWithNoKnownPageLinksToASearchForItOnEachSite() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { answers in
            answers.details[ShowDetailHarness.showID] = TmdbFixtures.showDetail(id: ShowDetailHarness.showID, name: "Pluribus", imdbID: nil)
        }
        let model = await harness.loadedModel()

        #expect(model.imdbURL?.absoluteString == "https://www.imdb.com/find?q=Pluribus")
        #expect(model.rottenTomatoesURL?.absoluteString == "https://www.rottentomatoes.com/search?search=Pluribus")
        #expect(model.scoresRead)
    }

    @Test func aPageOpenedAgainStartsWithTheScoresTheFirstRead() async {
        let harness = ShowDetailHarness(scores: ExternalRatings(imdbRating: 8.7, rottenTomatoesPage: page))
        let first = harness.model()
        #expect(!first.scoresRead)
        await first.load()

        let second = harness.model()
        #expect(second.scoresRead)
        #expect(second.externalRatings == ExternalRatings(imdbRating: 8.7, rottenTomatoesPage: page))
    }
}
