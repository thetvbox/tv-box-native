import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct GroupRatingsBookTests {
    private let shows = FakeShowRowBackend<ShowRating>(rows: [DataFixtures.showRating(show: 1), DataFixtures.showRating(show: 2)])
    private let seasons = FakeSeasonRatingBackend(ratings: [DataFixtures.seasonRating(show: 2)])

    @Test func readingAheadKeepsEachShowsRatingsApart() async {
        let book = GroupRatingsBook(shows: shows, seasons: seasons)

        await book.readAhead(showIDs: [1, 2, 3])

        #expect(book.known(showID: 1)?.shows.count == 1)
        #expect(book.known(showID: 1)?.seasons.isEmpty == true)
        #expect(book.known(showID: 2)?.seasons.count == 1)
        #expect(book.known(showID: 3) == GroupRatings())
        #expect(book.known(showID: 4) == nil)
    }

    @Test func aFailedReadAheadLeavesThePageToReadItsOwn() async throws {
        let book = GroupRatingsBook(shows: shows, seasons: seasons)
        shows.failure = TestError()
        await book.readAhead(showIDs: [1])
        #expect(book.known(showID: 1) == nil)

        shows.failure = nil
        #expect(try await book.read(showID: 1).shows.count == 1)
        shows.failure = TestError()
        await book.readAhead(showIDs: [1])
        #expect(book.known(showID: 1)?.shows.count == 1, "nothing is asked again for a show already read")
    }
}
