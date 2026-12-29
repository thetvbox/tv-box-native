import Foundation
import Testing
import TVBoxData
import TVBoxRecap
import TVBoxTestSupport

struct RecapBuilderTests {
    private let source = RecapSource(
        ratings: [
            DataFixtures.showRating(show: 1, name: "Severance", rating: 4.5, at: "2026-02-01T12:00:00Z"),
            DataFixtures.showRating(show: 2, name: "Andor", rating: 5, at: "2026-03-01T12:00:00Z"),
            DataFixtures.showRating(show: 3, name: "The Bear", rating: 5, at: "2026-04-01T12:00:00Z"),
            DataFixtures.showRating(show: 4, name: "Slow Horses", rating: 3, at: "2024-06-01T12:00:00Z")
        ],
        seasonRatings: [],
        summaries: [
            DataFixtures.showSummary(show: 2, name: "Andor", watched: 2, total: 2, lastWatchedAt: "2026-03-02T12:00:00Z"),
            DataFixtures.showSummary(show: 3, name: "The Bear", watched: 1, total: 1, lastWatchedAt: "2026-05-02T12:00:00Z"),
            DataFixtures.showSummary(show: 5, name: "Lost", watched: 1, total: 1, unknown: true),
            DataFixtures.showSummary(show: 6, name: "Shōgun", watched: 1, total: 1, lastWatchedAt: "2025-01-02T12:00:00Z"),
            DataFixtures.showSummary(show: 1, name: "Severance", watched: 1, total: 19, lastWatchedAt: "2026-03-02T12:00:00Z")
        ],
        watched: [
            DataFixtures.episode(show: 2, name: "Andor", episode: 1, at: "2026-03-02T12:00:00Z", runtime: 45),
            DataFixtures.episode(show: 2, name: "Andor", episode: 2, at: "2026-03-02T13:00:00Z", runtime: 45),
            DataFixtures.episode(show: 3, name: "The Bear", episode: 1, at: "2026-05-02T12:00:00Z", runtime: nil),
            DataFixtures.episode(show: 1, name: "Severance", episode: 1, at: "2026-05-03T12:00:00Z", runtime: 50),
            DataFixtures.episode(show: 6, name: "Shōgun", episode: 1, at: "2025-01-02T12:00:00Z"),
            DataFixtures.episode(show: 5, name: "Lost", episode: 1, unknown: true)
        ],
        rewatches: [
            DataFixtures.rewatch(show: 4, name: "Slow Horses", at: "2026-07-01T12:00:00Z"),
            DataFixtures.rewatch(show: 4, name: "Slow Horses", at: "2026-08-01T12:00:00Z"),
            DataFixtures.rewatch(show: 6, name: "Shōgun", at: "2023-08-01T12:00:00Z")
        ]
    )

    @Test func everyYearWithDatedActivityIsOfferedNewestFirst() {
        #expect(RecapBuilder.years(in: source, calendar: .utc) == [2026, 2025, 2024, 2023])
    }

    @Test func aYearCountsWhatWasWatchedFinishedRatedAndRewatched() throws {
        let recap = RecapBuilder.recap(year: 2026, from: source, calendar: .utc)

        #expect(recap.year == 2026)
        #expect(recap.finished.map(\.showName) == ["The Bear", "Andor"])
        #expect(recap.episodesWatched == 4)
        #expect(recap.episodesByMonth == [0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0, 0])
        #expect(recap.minutesWatched == 140)
        #expect(recap.hoursWatched == 2)
        #expect(recap.ratings.map(\.showName) == ["The Bear", "Andor", "Severance"])
        #expect(recap.topRated?.showName == "The Bear")
        #expect(try #require(recap.averageRating) > 4.8)
        #expect(recap.busiestMonth == 3)
        #expect(recap.minutesByMonth == [0, 0, 90, 0, 50, 0, 0, 0, 0, 0, 0, 0])
        #expect(recap.topShows.map(\.name) == ["Andor", "Severance", "The Bear"])
        #expect(recap.topShows.map(\.count) == [2, 1, 1])
        #expect(recap.topShows.map(\.hours) == [2, 1, nil])
        #expect(recap.showsWatched == 3)
        #expect(recap.chapters == RecapChapter.allCases)
        #expect(recap.rewatches.map(\.name) == ["Slow Horses"])
        #expect(recap.rewatchCount == 2)
    }

    @Test func aQuietYearHasNoBusiestMonthAverageOrTopRating() {
        let recap = RecapBuilder.recap(year: 2023, from: source, calendar: .utc)

        #expect(recap.episodesWatched == 0)
        #expect(recap.busiestMonth == nil)
        #expect(recap.averageRating == nil)
        #expect(recap.topRated == nil)
        #expect(recap.finished.isEmpty)
        #expect(recap.rewatchCount == 1)
        #expect(recap.chapters.map(\.id) == ["opening", "rewatches", "sharing"])
    }

    @Test func onlyTheMostWatchedShowsAreListed() {
        let watched = (1...7).flatMap { show in
            (1...show).map { DataFixtures.episode(show: show, name: "Show \(show)", episode: $0, at: "2026-01-02T12:00:00Z") }
        }
        let busy = RecapSource(ratings: [], seasonRatings: [], summaries: [], watched: watched, rewatches: [])

        let recap = RecapBuilder.recap(year: 2026, from: busy, calendar: .utc)

        #expect(recap.topShows.map(\.id) == [7, 6, 5, 4, 3])
        #expect(recap.showsWatched == 7)
        #expect(recap.busiestMonth == 1)
    }

    @Test func showsWatchedJustAsMuchGoByName() {
        let watched = [(1, "Tires"), (2, "Andor")].map { show, name in
            DataFixtures.episode(show: show, name: name, episode: 1, at: "2026-01-02T12:00:00Z", runtime: 30)
        }
        let source = RecapSource(ratings: [], seasonRatings: [], summaries: [], watched: watched, rewatches: [])
        #expect(RecapBuilder.recap(year: 2026, from: source, calendar: .utc).topShows.map(\.name) == ["Andor", "Tires"])
    }

    @Test func aShowRatedByItsSeasonsCountsOnceLikeOnProfile() throws {
        let rated = RecapSource(
            ratings: [
                DataFixtures.showRating(show: 1, name: "Severance", rating: 4, at: "2026-02-01T12:00:00Z"),
                DataFixtures.showRating(show: 4, name: "Slow Horses", rating: 3, at: "2024-06-01T12:00:00Z")
            ],
            seasonRatings: [
                DataFixtures.seasonRating(show: 1, name: "Severance", season: 1, rating: 5, at: "2026-02-01T12:00:00Z"),
                DataFixtures.seasonRating(show: 2, name: "Andor", season: 1, rating: 4.5, at: "2026-03-01T12:00:00Z"),
                DataFixtures.seasonRating(show: 2, name: "Andor", season: 2, rating: 5, at: "2026-04-01T12:00:00Z"),
                DataFixtures.seasonRating(show: 4, name: "Slow Horses", season: 5, rating: 4.5, at: "2026-05-01T12:00:00Z"),
                DataFixtures.seasonRating(show: 3, name: "The Bear", season: 1, rating: 2, at: "2025-05-01T12:00:00Z")
            ],
            summaries: [],
            watched: [],
            rewatches: []
        )

        let recap = RecapBuilder.recap(year: 2026, from: rated, calendar: .utc)

        #expect(recap.ratings.map(\.showName) == ["Andor", "Slow Horses", "Severance"])
        #expect(recap.ratings.map(\.rating) == [5, 4.5, 4])
        #expect(try #require(recap.averageRating) == 4.5)
        #expect(RecapBuilder.years(in: rated, calendar: .utc) == [2026, 2025, 2024])
    }

    @Test func theMostWatchedAndTheBusiestMonthGoByTimeAsWatchTimeDoes() {
        let watched = (1...3).map {
            DataFixtures.episode(show: 1, name: "Tires", episode: $0, at: "2026-01-02T12:00:00Z", runtime: 20)
        } + (1...2).map {
            DataFixtures.episode(show: 2, name: "Severance", episode: $0, at: "2026-02-02T12:00:00Z", runtime: 50)
        }
        let recap = RecapBuilder.recap(
            year: 2026,
            from: RecapSource(ratings: [], seasonRatings: [], summaries: [], watched: watched, rewatches: []),
            calendar: .utc
        )

        #expect(recap.topShows.map(\.name) == ["Severance", "Tires"])
        #expect(recap.busiestMonth == 2)
        #expect(recap.monthTotals == recap.minutesByMonth)
    }
}
