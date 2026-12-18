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
        #expect(watch.scopes == [.allTime, .year(2026), .year(2025), .dateUnknown])
        #expect(watch.bars.map(\.scope) == [.year(2025), .year(2026), .dateUnknown])
    }

    @Test func theCurrentYearIsListedEvenBeforeAnythingIsLoggedInIt() {
        let watch = breakdown(currentYear: 2027, undated: [])

        #expect(watch.years.first == WatchTimeTotal(scope: .year(2027), episodes: 0, minutes: 0))
        #expect(watch.dateUnknown == nil)
        #expect(watch.total(for: .dateUnknown) == WatchTimeTotal(scope: .dateUnknown, episodes: 0, minutes: 0))
        #expect(watch.total(for: .year(1999)) == WatchTimeTotal(scope: .year(1999), episodes: 0, minutes: 0))
        #expect(watch.scopes.last == .year(2025))
    }

    @Test func daysAppearOnlyFromTwoWholeDays() {
        let oneDay = 24 * 60
        #expect(WatchTimeTotal(scope: .allTime, episodes: 1, minutes: oneDay * 2 - 1).days == nil)
        #expect(WatchTimeTotal(scope: .allTime, episodes: 1, minutes: oneDay * 2).days == 2)
        #expect(WatchTimeTotal(scope: .allTime, episodes: 1, minutes: 89).hours == 1)
        #expect(WatchTimeTotal(scope: .allTime, episodes: 1, minutes: 90).hours == 2)
    }
}
