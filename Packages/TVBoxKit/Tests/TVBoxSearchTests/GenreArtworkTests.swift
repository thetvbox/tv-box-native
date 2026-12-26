import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxSearch

@MainActor
struct GenreArtworkTests {
    private let tmdb = FakeTmdbService()

    @Test func eachGenreGetsArtworkOfItsOwnAskedForOnce() async {
        let model = SearchFixtures.model(tmdb: tmdb)
        await model.loadGenreArtwork()
        #expect(tmdb.queryCalls.isEmpty, "there are no tiles to fill before the genres are known")

        tmdb.configure { answers in
            answers.genres = [SearchFixtures.genre(35, "Comedy"), SearchFixtures.genre(18, "Drama"), SearchFixtures.genre(80, "Crime")]
            answers.providerList = [SearchFixtures.provider(8, "Netflix", priority: 1), SearchFixtures.provider(15, "Hulu", priority: 2)]
            answers.discovered = [
                TmdbFixtures.showSummary(1, genres: [18]), TmdbFixtures.showSummary(2, genres: [18], backdrop: "/one.jpg"),
                TmdbFixtures.showSummary(3, genres: [18], backdrop: "/two.jpg")
            ]
        }
        await model.loadFacets()
        await model.loadGenreArtwork()
        #expect(model.genreArtwork == [18: "/one.jpg", 35: "/two.jpg"], "a genre with nothing left to show goes without")
        #expect(Set(tmdb.queryCalls.map(\.anyGenreIDs)) == [[18], [35], [80]])
        #expect(tmdb.queryCalls.allSatisfy { $0.providerIDs == [8, 15] }, "the artwork is of shows that can be watched here")

        await model.loadGenreArtwork()
        #expect(tmdb.queryCalls.count == 3)
    }
}
