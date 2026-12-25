import Foundation
import Testing
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailLinksTests {
    private let page = URL(string: "https://www.rottentomatoes.com/tv/severance")

    @Test func theScoresLinkToTheShowsPagesOnceItLoads() async {
        let model = ShowDetailHarness(tomatoes: page).model()
        #expect(model.imdbURL == nil)
        #expect(model.rottenTomatoesURL == nil)

        await model.load()

        #expect(model.imdbURL?.absoluteString == "https://www.imdb.com/title/tt11280740")
        #expect(model.rottenTomatoesURL == page)
    }

    @Test func aScoreWithNoKnownPageLinksToASearchForTheShow() async {
        let model = await ShowDetailHarness(scores: ExternalRatings(imdbRating: nil, rottenTomatoesScore: 97)).loadedModel()

        #expect(model.rottenTomatoesURL?.absoluteString == "https://www.rottentomatoes.com/search?search=Severance")
    }

    @Test func aShowKnownToNeitherSiteLinksToNeither() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { answers in
            answers.details[ShowDetailHarness.showID] = TmdbFixtures.showDetail(id: ShowDetailHarness.showID, name: "Pluribus", imdbID: nil)
        }
        let model = await harness.loadedModel()

        #expect(model.imdbURL == nil)
        #expect(model.rottenTomatoesURL == nil)
    }
}
