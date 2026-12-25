import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct ScoreBookTests {
    private let show = TmdbFixtures.showDetail(id: 7, name: "Severance", imdbID: "tt1")
    private let page = URL(string: "https://www.rottentomatoes.com/tv/severance")
    private let traktPage = URL(string: "https://www.rottentomatoes.com/tv/severance_2022")

    private func read(_ book: ScoreBook) async -> ExternalRatings? {
        var latest: ExternalRatings?
        for await scores in book.readings(of: show) { latest = scores }
        return latest
    }

    @Test func theBestSourceWinsAndTheOthersFillWhatItLacks() async {
        let book = ScoreBook(
            trakt: FakeTraktService(scores: ExternalRatings(imdbRating: 8.7, rottenTomatoesPage: traktPage)),
            omdb: FakeOmdbService(ratings: ExternalRatings(imdbRating: 8.1, rottenTomatoesScore: 97)),
            tomatoes: FakeRottenTomatoesPages(page: page)
        )

        let scores = await read(book)

        #expect(scores == ExternalRatings(imdbRating: 8.7, rottenTomatoesScore: 97, rottenTomatoesPage: traktPage))
        #expect(book.known(showID: 7) == scores)
    }

    @Test func aShowNoServiceKnowsHasNoScores() async {
        let book = ScoreBook(trakt: FakeTraktService(), omdb: FakeOmdbService(), tomatoes: FakeRottenTomatoesPages())

        #expect(await read(book) == nil)
        #expect(book.known(showID: 7) == nil)
    }

    @Test func readingAheadKeepsEachShowsScores() async {
        let book = ScoreBook(
            trakt: FakeTraktService(scores: ExternalRatings(audienceScore: 80)),
            omdb: FakeOmdbService(),
            tomatoes: FakeRottenTomatoesPages()
        )

        await book.readAhead([show, show])
        await book.readAhead([show])

        #expect(book.known(showID: 7) == ExternalRatings(audienceScore: 80))
    }
}
