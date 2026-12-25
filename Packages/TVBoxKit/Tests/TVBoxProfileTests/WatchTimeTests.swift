import Foundation
import Testing
import TVBoxData
import TVBoxProfile
import TVBoxTestSupport

struct WatchTimeTests {
    private let summaries = [
        DataFixtures.showSummary(show: 1, watched: 3),
        DataFixtures.showSummary(show: 2, watched: 4)
    ]
    private let dated = [
        DataFixtures.episode(show: 1, episode: 1, at: "2025-12-31T23:30:00Z", runtime: 60),
        DataFixtures.episode(show: 1, episode: 2, at: "2026-01-01T00:30:00Z", runtime: 30),
        DataFixtures.episode(show: 1, episode: 3, at: "2026-06-01T12:00:00Z", runtime: nil)
    ]
    private let undated = [DataFixtures.undatedSummary(show: 2, count: 4)]

    private func breakdown(currentYear: Int = 2026, undated: [UndatedShowWatchSummary]? = nil) -> WatchTimeBreakdown {
        WatchTimeBreakdown(summaries: summaries, dated: dated, undated: undated ?? self.undated, currentYear: currentYear, calendar: .utc)
    }

    @Test func allTimeTotalsEveryShowAndEachYearCountsItsOwnEpisodes() {
        let watch = breakdown()

        #expect(watch.allTime == WatchTimeTotal(scope: .allTime, episodes: 7, minutes: 280))
        #expect(watch.years == [
            WatchTimeTotal(scope: .year(2026), episodes: 2, minutes: 30),
            WatchTimeTotal(scope: .year(2025), episodes: 1, minutes: 60)
        ])
        #expect(watch.total(for: .year(2025)).hours == 1)
    }

    @Test func dateUnknownHoldsTheUndatedEpisodesAndTheMinutesNoYearAccountsFor() {
        let watch = breakdown()

        #expect(watch.dateUnknown == WatchTimeTotal(scope: .dateUnknown, episodes: 4, minutes: 190))
        #expect(watch.total(for: .dateUnknown).episodes == 4)
        #expect(watch.bars.map(\.scope) == [.year(2025), .year(2026), .dateUnknown])
    }

    @Test func theCurrentYearIsListedEvenBeforeAnythingIsLoggedInIt() {
        let watch = breakdown(currentYear: 2027, undated: [])

        #expect(watch.years.first == WatchTimeTotal(scope: .year(2027), episodes: 0, minutes: 0))
        #expect(watch.dateUnknown == nil)
        #expect(watch.total(for: .dateUnknown) == WatchTimeTotal(scope: .dateUnknown, episodes: 0, minutes: 0))
        #expect(watch.total(for: .year(1999)) == WatchTimeTotal(scope: .year(1999), episodes: 0, minutes: 0))
        #expect(watch.years.last?.scope == .year(2025))
    }

    @Test func aYearsMinutesSpreadOverItsDaysOrTheDaysSoFar() {
        let watch = breakdown()
        let secondOfJanuary = DataFixtures.date("2026-01-02T12:00:00Z")

        #expect(watch.currentYear == 2026)
        #expect(watch.firstYear == 2025)
        #expect(watch.minutesADay(in: .year(2026), now: secondOfJanuary, calendar: .utc) == 15)
        #expect(watch.minutesADay(in: .year(2025), now: secondOfJanuary, calendar: .utc) == nil, "under a minute a day")
        #expect(watch.minutesADay(in: .allTime, now: secondOfJanuary, calendar: .utc) == nil)
        let undatedOnly = WatchTimeBreakdown(summaries: summaries, dated: [], undated: undated, currentYear: 2026, calendar: .utc)
        #expect(undatedOnly.firstYear == nil)
        #expect(undatedOnly.minutesADay(in: .year(2026)) == nil)
    }

    @Test func hoursRoundToTheNearest() {
        #expect(WatchTimeTotal(scope: .allTime, episodes: 1, minutes: 89).hours == 1)
        #expect(WatchTimeTotal(scope: .allTime, episodes: 1, minutes: 90).hours == 2)
        let show = ShowRef(id: 1, name: "Show", posterPath: nil)
        #expect(MostWatchedShow(show: show, minutes: 10).hours == 1, "never none")
        #expect(MostWatchedShow(show: show, minutes: 170).hours == 3)
    }

    @Test func aYearsMinutesFallInTheirMonths() {
        let watch = breakdown()

        #expect(watch.minutesByMonth(in: 2025) == Array(repeating: 0, count: 11) + [60])
        #expect(watch.minutesByMonth(in: 2026).first == 30)
        #expect(watch.minutesByMonth(in: 1999).isEmpty)
    }

    @Test func theMostWatchedShowIsTheLongestOfItsStretch() {
        let watch = breakdown()

        #expect(watch.mostWatched(in: .allTime)?.show.id == 2)
        #expect(watch.mostWatched(in: .year(2026))?.minutes == 30)
        #expect(watch.mostWatched(in: .year(2026))?.show.id == 1)
        #expect(watch.mostWatched(in: .dateUnknown)?.show.id == 2)
        #expect(watch.mostWatched(in: .year(1999)) == nil)
    }

    @Test func comparisonsStartWithTheEasiestNumberToPictureAndLeaveOutWhatDoesNotFit() {
        let comparisons = WatchTimeComparison.fitting(132 * 60)

        #expect(comparisons.first == WatchTimeComparison(kind: .flights, count: 9))
        #expect(comparisons.contains(WatchTimeComparison(kind: .orbits, count: 85)))
        #expect(comparisons.contains(WatchTimeComparison(kind: .moonTrips, count: 1)))
        #expect(WatchTimeComparison.fitting(100).map(\.kind) == [.orbits, .matches])
        #expect(WatchTimeComparison.fitting(20).isEmpty)
    }
}
