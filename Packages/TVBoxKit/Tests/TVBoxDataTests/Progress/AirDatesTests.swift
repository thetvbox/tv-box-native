import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct AirDatesTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 13)) ?? .now
    }

    private func isFuture(_ text: String) -> Bool {
        AirDates.isFuture(text, now: now, calendar: calendar)
    }

    @Test func aLaterDateIsInTheFuture() {
        #expect(isFuture("2026-06-16"))
        #expect(isFuture("2027-01-01"))
    }

    @Test func todayAndEarlierAreNotInTheFuture() {
        #expect(!isFuture("2026-06-15"))
        #expect(!isFuture("2026-06-14"))
    }

    @Test func malformedDatesAreNotInTheFuture() {
        #expect(!isFuture(""))
        #expect(!isFuture("2026-06"))
        #expect(!isFuture("soon"))
        #expect(!isFuture("2026-0-15"))
        #expect(!isFuture("2026-06-15-01"))
    }

    @Test func theCorrectedDateWins() {
        let episode = TmdbFixtures.episode(number: 1, airDate: "2026-01-01")
        let corrected = [EpisodeKey(season: 1, episode: 1): "2026-02-02"]
        #expect(AirDates.effective(for: episode, corrected: corrected) == "2026-02-02")
    }

    @Test func withoutACorrectionTmdbsDateIsUsed() {
        let episode = TmdbFixtures.episode(number: 1, airDate: "2026-01-01")
        #expect(AirDates.effective(for: episode, corrected: [:]) == "2026-01-01")
    }

    @Test func anEpisodeTmdbHasNoDateForHasNoEffectiveDate() {
        let episode = TmdbFixtures.episode(number: 1, airDate: nil)
        let corrected = [EpisodeKey(season: 1, episode: 1): "2026-02-02"]
        #expect(AirDates.effective(for: episode, corrected: corrected) == nil)
    }

    @Test func theNextUpcomingEpisodeIsTheFirstOneNotYetAired() {
        let episodes = [
            TmdbFixtures.episode(number: 1, airDate: "2026-06-01"),
            TmdbFixtures.episode(number: 2, airDate: "2026-06-20"),
            TmdbFixtures.episode(number: 3, airDate: "2026-06-27")
        ]
        let next = AirDates.nextUpcoming(in: episodes, corrected: [:], now: now, calendar: calendar)
        #expect(next?.episodeNumber == 2)
    }

    @Test func aCorrectionCanMoveAnEpisodeIntoTheFuture() {
        let episodes = [TmdbFixtures.episode(number: 1, airDate: "2026-06-01")]
        let corrected = [EpisodeKey(season: 1, episode: 1): "2026-07-01"]
        #expect(AirDates.nextUpcoming(in: episodes, corrected: corrected, now: now, calendar: calendar)?.episodeNumber == 1)
    }

    @Test func undatedEpisodesAreSkipped() {
        let episodes = [TmdbFixtures.episode(number: 1, airDate: nil), TmdbFixtures.episode(number: 2, airDate: "2026-06-20")]
        #expect(AirDates.nextUpcoming(in: episodes, corrected: [:], now: now, calendar: calendar)?.episodeNumber == 2)
    }

    @Test func aSeasonThatHasFullyAiredHasNoUpcomingEpisode() {
        let episodes = [TmdbFixtures.episode(number: 1, airDate: "2026-06-01")]
        #expect(AirDates.nextUpcoming(in: episodes, corrected: [:], now: now, calendar: calendar) == nil)
    }

    @Test func theDefaultsUseTheCurrentTimeAndCalendar() {
        #expect(!AirDates.isFuture("2000-01-01"))
        #expect(AirDates.isFuture("2999-01-01"))
        #expect(AirDates.nextUpcoming(in: [TmdbFixtures.episode(number: 1, airDate: "2999-01-01")], corrected: [:])?.episodeNumber == 1)
    }
}
