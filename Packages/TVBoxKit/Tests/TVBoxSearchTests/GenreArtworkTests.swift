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
        #expect(tmdb.discoverCalls.isEmpty, "there are no tiles to fill before the genres are known")

        tmdb.configure { answers in
            answers.genres = [SearchFixtures.genre(35, "Comedy"), SearchFixtures.genre(18, "Drama"), SearchFixtures.genre(80, "Crime")]
            answers.providerList = [SearchFixtures.provider(8, "Netflix", priority: 1), SearchFixtures.provider(15, "Hulu", priority: 2)]
            answers.discovered = [
                listed(1, backdrop: nil), listed(2, backdrop: "/one.jpg"), listed(3, backdrop: "/two.jpg")
            ]
        }
        await model.loadFacets()
        await model.loadGenreArtwork()
        #expect(model.genreArtwork == [18: "/one.jpg", 35: "/two.jpg"], "a genre with nothing left to show goes without")
        #expect(Set(tmdb.discoverCalls.map(\.genreIDs)) == [[18], [35], [80]])
        #expect(tmdb.discoverCalls.allSatisfy { $0.providerIDs == [8, 15] }, "the artwork is of shows that can be watched here")

        await model.loadGenreArtwork()
        #expect(tmdb.discoverCalls.count == 3)
    }

    private func listed(_ id: Int, backdrop: String?) -> TmdbShowSummary {
        TmdbFixtures.decode(TmdbShowSummary.self, [
            "id": id, "name": "Show \(id)", "poster_path": NSNull(), "first_air_date": "2024-01-01", "vote_average": 8,
            "genre_ids": [18], "backdrop_path": backdrop as Any? ?? NSNull()
        ])
    }
}
