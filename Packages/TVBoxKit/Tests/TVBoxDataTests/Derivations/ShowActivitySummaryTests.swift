import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

struct ShowActivitySummaryTests {
    private func activity(_ showID: Int, in list: [ShowActivity]) throws -> ShowActivity {
        try #require(list.first { $0.showID == showID })
    }

    @Test func aRatingAloneCreatesAnEntry() throws {
        let rating = DataFixtures.showRating(show: 1, rating: 4.5, at: "2026-03-01T00:00:00Z")
        let list = ShowActivitySummary.summarize(ratings: [rating], watched: [])

        let entry = try activity(1, in: list)
        #expect(entry.rating == 4.5)
        #expect(entry.ratedAt == DataFixtures.date("2026-03-01T00:00:00Z"))
        #expect(entry.watchedCount == 0)
        #expect(!entry.finished)
    }

    @Test func watchedEpisodesCountAndTrackTheLatestOne() throws {
        let rows = [
            DataFixtures.episode(show: 1, episode: 1, at: "2026-01-01T00:00:00Z", total: 3),
            DataFixtures.episode(show: 1, episode: 2, at: "2026-01-03T00:00:00Z", total: 3),
            DataFixtures.episode(show: 1, episode: 3, at: "2026-01-02T00:00:00Z", total: 3)
        ]
        let entry = try activity(1, in: ShowActivitySummary.summarize(ratings: [], watched: rows))

        #expect(entry.watchedCount == 3)
        #expect(entry.totalEpisodes == 3)
        #expect(entry.lastWatchedAt == DataFixtures.date("2026-01-03T00:00:00Z"))
        #expect(entry.finished)
        #expect(entry.finishedAt == entry.lastWatchedAt)
    }

    @Test func aShowIsNotFinishedUntilEveryKnownEpisodeIsWatched() throws {
        let rows = [DataFixtures.episode(show: 1, episode: 1, total: 3)]
        let entry = try activity(1, in: ShowActivitySummary.summarize(ratings: [], watched: rows))

        #expect(!entry.finished)
        #expect(entry.finishedAt == nil)
    }

    @Test func aShowWithAnUnknownTotalIsNeverFinished() throws {
        let rows = [DataFixtures.episode(show: 1, episode: 1, total: nil)]
        let entry = try activity(1, in: ShowActivitySummary.summarize(ratings: [], watched: rows))
        #expect(!entry.finished)
        #expect(entry.totalEpisodes == nil)
    }

    @Test func theLargestKnownTotalWins() throws {
        let rows = [DataFixtures.episode(show: 1, episode: 1, total: 8), DataFixtures.episode(show: 1, episode: 2, total: 10)]
        let started = [DataFixtures.started(show: 1, total: 9)]
        let entry = try activity(1, in: ShowActivitySummary.summarize(ratings: [], watched: rows, started: started))
        #expect(entry.totalEpisodes == 10)
    }

    @Test func finishingWithAnUnknownDateCarriesTheFlag() throws {
        let rows = [DataFixtures.episode(show: 1, episode: 1, at: "2026-01-01T00:00:00Z", unknown: true, total: 1)]
        let entry = try activity(1, in: ShowActivitySummary.summarize(ratings: [], watched: rows))

        #expect(entry.finished)
        #expect(entry.finishedAtUnknown)
        #expect(entry.lastWatchedAtUnknown)
    }

    @Test func aStartedShowRecordsWhenAndHowLong() throws {
        let list = ShowActivitySummary.summarize(ratings: [], watched: [], started: [DataFixtures.started(show: 1, total: 12)])
        let entry = try activity(1, in: list)

        #expect(entry.started)
        #expect(entry.startedAt == DataFixtures.date(DataFixtures.defaultDate))
        #expect(entry.totalEpisodes == 12)
    }

    @Test func showsKeepTheOrderTheyWereFirstSeen() {
        let list = ShowActivitySummary.summarize(
            ratings: [DataFixtures.showRating(show: 3)],
            watched: [DataFixtures.episode(show: 2), DataFixtures.episode(show: 1), DataFixtures.episode(show: 2, episode: 2)],
            started: [DataFixtures.started(show: 4)]
        )
        #expect(list.map(\.showID) == [3, 4, 2, 1])
    }

    @Test func dismissedAndDroppedMarkOnlyShowsThatHaveActivity() throws {
        let list = ShowActivitySummary.summarize(
            ratings: [],
            watched: [DataFixtures.episode(show: 1)],
            dismissed: [DataFixtures.dismissed(show: 1), DataFixtures.dismissed(show: 9)],
            dropped: [DataFixtures.dropped(show: 1, at: "2026-05-05T00:00:00Z"), DataFixtures.dropped(show: 9)]
        )

        #expect(list.map(\.showID) == [1])
        let entry = try activity(1, in: list)
        #expect(entry.dismissed)
        #expect(entry.dropped)
        #expect(entry.droppedAt == DataFixtures.date("2026-05-05T00:00:00Z"))
    }

    @Test func summariesGiveTheSameShapeFromPreAggregatedTotals() throws {
        let list = ShowActivitySummary.summarize(
            ratings: [DataFixtures.showRating(show: 1, rating: 5)],
            summaries: [DataFixtures.showSummary(show: 1, watched: 10, total: 10, lastWatchedAt: "2026-02-02T00:00:00Z", unknown: true)]
        )

        let entry = try activity(1, in: list)
        #expect(entry.rating == 5)
        #expect(entry.watchedCount == 10)
        #expect(entry.finished)
        #expect(entry.finishedAt == DataFixtures.date("2026-02-02T00:00:00Z"))
        #expect(entry.finishedAtUnknown)
    }

    @Test func aSummaryShortOfTheTotalIsNotFinished() throws {
        let list = ShowActivitySummary.summarize(ratings: [], summaries: [DataFixtures.showSummary(show: 1, watched: 3, total: 10)])
        #expect(try !activity(1, in: list).finished)
    }

    @Test func summariesAlsoTakeStartedDismissedAndDroppedRows() throws {
        let list = ShowActivitySummary.summarize(
            ratings: [],
            summaries: [DataFixtures.showSummary(show: 1, watched: 2, total: nil), DataFixtures.showSummary(show: 2, watched: 1, total: 5)],
            started: [DataFixtures.started(show: 1, total: 8), DataFixtures.started(show: 3, total: 4)],
            dismissed: [DataFixtures.dismissed(show: 2)],
            dropped: [DataFixtures.dropped(show: 3, at: "2026-05-05T00:00:00Z")]
        )

        let started = try activity(1, in: list)
        #expect(started.started)
        #expect(started.totalEpisodes == 8)
        #expect(!started.finished)
        #expect(try activity(2, in: list).dismissed)
        #expect(try activity(3, in: list).droppedAt == DataFixtures.date("2026-05-05T00:00:00Z"))
    }

    @Test func addingNoWatchedRowsChangesNothing() {
        var builder = ShowActivityBuilder()
        builder.addWatched([])
        #expect(builder.entries.isEmpty)
    }
}
