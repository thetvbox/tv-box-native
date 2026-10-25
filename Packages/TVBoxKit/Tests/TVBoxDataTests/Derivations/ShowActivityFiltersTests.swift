import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct ShowActivityFiltersTests {
    private func summarize(
        ratings: [ShowRating] = [],
        watched: [EpisodeWatched] = [],
        started: [ShowStarted] = [],
        dismissed: [ShowDismissed] = [],
        dropped: [ShowDropped] = []
    ) -> [ShowActivity] {
        ShowActivitySummary.summarize(ratings: ratings, watched: watched, started: started, dismissed: dismissed, dropped: dropped)
    }

    @Test func nowWatchingHoldsUnfinishedShowsWithProgress() {
        let activities = summarize(
            ratings: [DataFixtures.showRating(show: 5)],
            watched: [
                DataFixtures.episode(show: 1, at: "2026-01-01T00:00:00Z", total: 5),
                DataFixtures.episode(show: 2, at: "2026-01-05T00:00:00Z", total: 1),
                DataFixtures.episode(show: 3, at: "2026-01-02T00:00:00Z", total: 5),
                DataFixtures.episode(show: 4, at: "2026-01-03T00:00:00Z", total: 5)
            ],
            started: [DataFixtures.started(show: 6, at: "2026-01-04T00:00:00Z")],
            dismissed: [DataFixtures.dismissed(show: 3)],
            dropped: [DataFixtures.dropped(show: 4)]
        )

        let shows = ShowActivityFilters.nowWatching(activities).map(\.showID)

        #expect(shows == [6, 1])
    }

    @Test func nowWatchingSortsByTheLatestProgress() {
        let activities = summarize(
            watched: [
                DataFixtures.episode(show: 1, at: "2026-01-01T00:00:00Z", total: 5),
                DataFixtures.episode(show: 2, at: "2026-02-01T00:00:00Z", total: 5)
            ],
            started: [DataFixtures.started(show: 3, at: "2026-01-15T00:00:00Z")]
        )
        #expect(ShowActivityFilters.nowWatching(activities).map(\.showID) == [2, 3, 1])
    }

    @Test func watchHistoryHoldsFinishedAndRatedOnlyShows() {
        let activities = summarize(
            ratings: [DataFixtures.showRating(show: 1), DataFixtures.showRating(show: 2), DataFixtures.showRating(show: 3)],
            watched: [DataFixtures.episode(show: 2, total: 5), DataFixtures.episode(show: 4, total: 1)],
            started: [DataFixtures.started(show: 3)]
        )

        let shows = ShowActivityFilters.watchHistory(activities).map(\.showID)

        #expect(Set(shows) == [1, 4])
    }

    @Test func historySortsByRatingHighestFirstWithUnratedLast() {
        let activities = summarize(
            ratings: [DataFixtures.showRating(show: 1, rating: 3), DataFixtures.showRating(show: 2, rating: 5)],
            watched: [DataFixtures.episode(show: 3, total: 1), DataFixtures.episode(show: 4, total: 1)]
        )
        let sorted = ShowActivityFilters.sortHistory(activities, by: .rating).map(\.showID)
        #expect(Array(sorted.prefix(2)) == [2, 1])
        #expect(Set(sorted.suffix(2)) == [3, 4])
        #expect(Set(ShowActivityFilters.sortHistory(Array(activities.reversed()), by: .rating).map(\.showID).prefix(2)) == [1, 2])
    }

    @Test func historySortsByName() {
        let activities = summarize(ratings: [
            DataFixtures.showRating(show: 1, name: "Zed"),
            DataFixtures.showRating(show: 2, name: "alpha"),
            DataFixtures.showRating(show: 3, name: "Mid")
        ])
        #expect(ShowActivityFilters.sortHistory(activities, by: .name).map(\.showID) == [2, 3, 1])
    }

    @Test func historySortsRecentByFinishedOrRatedDate() {
        let activities = summarize(
            ratings: [DataFixtures.showRating(show: 1, at: "2026-03-01T00:00:00Z")],
            watched: [DataFixtures.episode(show: 2, at: "2026-04-01T00:00:00Z", total: 1)]
        )
        #expect(ShowActivityFilters.sortHistory(activities, by: .recent).map(\.showID) == [2, 1])
        #expect(ShowActivityFilters.sortHistory(activities, by: .platform).map(\.showID) == [2, 1])
    }

    @Test func recentPutsEntriesWithNoDateLast() {
        let activities = summarize(
            watched: [DataFixtures.episode(show: 1, at: "2026-04-01T00:00:00Z", total: 1)],
            started: [DataFixtures.started(show: 2)]
        )
        #expect(ShowActivityFilters.sortHistory(activities, by: .recent).map(\.showID) == [1, 2])
    }

    @Test func historySortsFinishedNewestFirstThenUnfinishedByName() {
        let activities = summarize(
            ratings: [DataFixtures.showRating(show: 3, name: "Beta"), DataFixtures.showRating(show: 4, name: "Alpha")],
            watched: [
                DataFixtures.episode(show: 1, at: "2026-01-01T00:00:00Z", total: 1),
                DataFixtures.episode(show: 2, at: "2026-02-01T00:00:00Z", total: 1)
            ]
        )
        #expect(ShowActivityFilters.sortHistory(activities, by: .finished).map(\.showID) == [2, 1, 4, 3])
    }

    @Test func finishedOrderPutsAFinishedShowBeforeAnUnfinishedOneEitherWay() {
        let activities = summarize(
            ratings: [DataFixtures.showRating(show: 1, name: "Rated")],
            watched: [DataFixtures.episode(show: 2, total: 1)]
        )
        #expect(ShowActivityFilters.sortHistory(activities, by: .finished).map(\.showID) == [2, 1])
        #expect(ShowActivityFilters.sortHistory(Array(activities.reversed()), by: .finished).map(\.showID) == [2, 1])
    }
}
