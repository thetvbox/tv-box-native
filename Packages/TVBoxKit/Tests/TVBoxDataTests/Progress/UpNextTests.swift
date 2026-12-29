import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct UpNextTests {
    private let calendar = Calendar.utc

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 13)) ?? .now
    }

    private let season = TmdbFixtures.seasonDetail(season: 2, episodes: [
        TmdbFixtures.episode(season: 2, number: 2, airDate: "2026-06-10"),
        TmdbFixtures.episode(season: 2, number: 1, airDate: "2026-05-01"),
        TmdbFixtures.episode(season: 2, number: 3, airDate: "2026-06-22"),
        TmdbFixtures.episode(season: 2, number: 4, airDate: nil)
    ])

    private func key(_ number: Int) -> EpisodeKey {
        EpisodeKey(season: 2, episode: number)
    }

    private func status(watched: Set<EpisodeKey>, corrected: [EpisodeKey: String] = [:]) -> UpNextStatus {
        UpNext.status(in: season, watched: watched, corrected: corrected, now: now, calendar: calendar)
    }

    @Test func theFirstUnwatchedEpisodeInOrderIsNext() {
        #expect(status(watched: []) == .ready(season.episodes[1], news: nil))
        #expect(status(watched: []).episode?.episodeNumber == 1)
    }

    @Test func anEpisodeThatAiredThisWeekIsNew() {
        #expect(status(watched: [key(1)]) == .ready(season.episodes[0], news: .episode))
    }

    @Test func theEpisodesToComeAreTodaysAndLaterOnesNotWatchedByTheirCorrectedDates() {
        let corrected = [key(2): "2026-06-15", key(1): "2026-06-29"]

        let airings = UpNext.airings(in: season, watched: [], corrected: corrected, now: now, calendar: calendar)

        #expect(airings.map(\.episode.episodeNumber) == [2, 3, 1])
        #expect(airings.first?.day == calendar.startOfDay(for: now))
        let left = UpNext.airings(in: season, watched: [key(3)], corrected: [:], now: now, calendar: calendar)
        #expect(left.isEmpty)
    }

    @Test func onlyEpisodesOutBeforeAnAiringAreLeftToWatchFirst() {
        let finale = TmdbFixtures.seasonDetail(season: 2, episodes: [
            TmdbFixtures.episode(season: 2, number: 1, airDate: "2026-01-01"),
            TmdbFixtures.episode(season: 2, number: 2, airDate: "2026-01-08"),
            TmdbFixtures.episode(season: 2, number: 3, airDate: nil),
            TmdbFixtures.episode(season: 2, number: 4, airDate: "2027-01-01")
        ])
        guard let airing = UpNext.airings(in: finale, watched: [], corrected: [:], now: now, calendar: calendar).last else {
            Issue.record("the finale is on its way")
            return
        }
        func count(watched: Set<EpisodeKey>) -> Int {
            UpNext.unwatchedCount(before: airing, in: finale, watched: watched, corrected: [:], calendar: calendar)
        }
        #expect(count(watched: []) == 2, "the third has no day yet, so there's nothing of it to watch")
        #expect(count(watched: [key(1)]) == 1)
    }

    private func dropped(on day: String, season number: Int, episodes: Int = 3) -> TmdbSeasonDetail {
        TmdbFixtures.seasonDetail(season: number, episodes: (1...episodes).map {
            TmdbFixtures.episode(season: number, number: $0, airDate: day)
        })
    }

    @Test func aSeasonThatCameOutTogetherIsNewOnlyUntilItIsStarted() {
        let season = dropped(on: "2026-06-12", season: 6)
        let fresh = UpNext.status(in: season, watched: [], corrected: [:], now: now, calendar: calendar)
        let started = UpNext.status(
            in: season, watched: [EpisodeKey(season: 6, episode: 1)], corrected: [:], now: now, calendar: calendar
        )

        #expect(fresh == .ready(season.episodes[0], news: .season))
        #expect(started == .ready(season.episodes[1], news: nil))
    }

    @Test func aNewShowsFirstEpisodeIsANewEpisodeRatherThanASeason() {
        let season = dropped(on: "2026-06-12", season: 1)
        #expect(UpNext.status(in: season, watched: [], corrected: [:], now: now, calendar: calendar)
            == .ready(season.episodes[0], news: .episode))
    }

    @Test func anEpisodeStillToAirSaysWhen() {
        let airs = calendar.date(from: DateComponents(year: 2026, month: 6, day: 22))
        #expect(status(watched: [key(1), key(2)]) == .airs(season.episodes[2], on: airs))
    }

    @Test func aCorrectedDateDecidesWhetherItIsOut() {
        let corrected = [key(3): "2026-06-15"]
        #expect(status(watched: [key(1), key(2)], corrected: corrected) == .ready(season.episodes[2], news: .episode))
    }

    @Test func anEpisodeWithNoDateIsNotOutYet() {
        #expect(status(watched: [key(1), key(2), key(3)]) == .airs(season.episodes[3], on: nil))
    }

    @Test func aFullyWatchedSeasonIsCaughtUp() {
        let status = status(watched: [key(1), key(2), key(3), key(4)])
        #expect(status == .caughtUp)
        #expect(status.episode == nil)
    }

    @Test func aDayIsReadOnlyFromAWellFormedDate() {
        #expect(AirDates.day("2026-06-22", calendar: calendar) == calendar.date(from: DateComponents(year: 2026, month: 6, day: 22)))
        #expect(AirDates.day("June", calendar: calendar) == nil)
    }

    @Test func aPickedDayIsRecordedAndTheOthersRecordNow() {
        let picked = DataFixtures.date("2026-01-02T00:00:00Z")
        #expect(WatchDate.on(picked).day(now: now) == picked)
        #expect(WatchDate.now.day(now: now) == now)
        #expect(WatchDate.unknown.day(now: now) == now)
    }

    @Test func trackedSeasonsLeaveOutSpecialsAndEmptySeasons() {
        let show = TmdbFixtures.showDetail(id: 1, seasons: [
            TmdbFixtures.seasonSummary(number: 2, episodes: 4),
            TmdbFixtures.seasonSummary(number: 0, episodes: 3),
            TmdbFixtures.seasonSummary(number: 1, episodes: 8),
            TmdbFixtures.seasonSummary(number: 3, episodes: 0)
        ])
        #expect(show.trackedSeasons.map(\.seasonNumber) == [1, 2])
    }
}
