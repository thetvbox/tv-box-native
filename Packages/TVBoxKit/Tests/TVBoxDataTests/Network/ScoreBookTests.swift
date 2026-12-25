import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct ScoreBookTests {
    private let show = TmdbFixtures.showDetail(id: 7, name: "Severance", imdbID: "tt1")
    private let scores = ExternalRatings(imdbRating: 8.7, rottenTomatoesScore: 97)

    @Test func aShowsScoresAreKeptOnceRead() async {
        let book = ScoreBook(trakt: FakeTraktService(scores: scores))
        #expect(book.known(showID: 7) == nil)

        #expect(await book.read(show) == scores)
        #expect(book.known(showID: 7) == scores)
    }

    @Test func aFailedReadKeepsWhatWasKnown() async {
        let trakt = FakeTraktService(scores: scores)
        let book = ScoreBook(trakt: trakt)
        _ = await book.read(show)
        trakt.answer(nil)

        #expect(await book.read(show) == scores)
    }

    @Test func aShowThatCannotBeReadHasNoScores() async {
        let book = ScoreBook(trakt: FakeTraktService())

        #expect(await book.read(show) == nil)
        #expect(book.known(showID: 7) == nil)
    }

    @Test func readingAheadReadsEachShowOnce() async {
        let trakt = FakeTraktService(scores: scores)
        let book = ScoreBook(trakt: trakt)

        await book.readAhead([show, show])
        await book.readAhead([show])

        #expect(book.known(showID: 7) == scores)
        #expect(trakt.reads == 1)
    }
}
