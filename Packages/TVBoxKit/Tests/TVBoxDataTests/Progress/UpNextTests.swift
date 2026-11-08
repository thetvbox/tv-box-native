import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct UpNextTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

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
        #expect(status(watched: []) == .ready(season.episodes[1], isNew: false))
        #expect(status(watched: []).episode?.episodeNumber == 1)
    }

    @Test func anEpisodeThatAiredThisWeekIsNew() {
        #expect(status(watched: [key(1)]) == .ready(season.episodes[0], isNew: true))
    }

    @Test func anEpisodeStillToAirSaysWhen() {
        let airs = calendar.date(from: DateComponents(year: 2026, month: 6, day: 22))
        #expect(status(watched: [key(1), key(2)]) == .airs(season.episodes[2], on: airs))
    }

    @Test func aCorrectedDateDecidesWhetherItIsOut() {
        let corrected = [key(3): "2026-06-15"]
        #expect(status(watched: [key(1), key(2)], corrected: corrected) == .ready(season.episodes[2], isNew: true))
    }

    @Test func anEpisodeWithNoDateIsNotOutYet() {
        #expect(status(watched: [key(1), key(2), key(3)]) == .airs(season.episodes[3], on: nil))
    }

    @Test func aFullyWatchedSeasonIsCaughtUp() {
        let status = status(watched: [key(1), key(2), key(3), key(4)])
        #expect(status == .caughtUp)
        #expect(status.episode == nil)
    }

    @Test func theNextAiringIsTheFirstEpisodeStillToAir() {
        let airing = UpNext.nextAiring(in: season, corrected: [:], now: now, calendar: calendar)
        #expect(airing?.episode.episodeNumber == 3)
        #expect(airing?.day == calendar.date(from: DateComponents(year: 2026, month: 6, day: 22)))
    }

    @Test func aSeasonThatHasAllAiredHasNoNextAiring() {
        let aired = TmdbFixtures.seasonDetail(episodes: [TmdbFixtures.episode(number: 1, airDate: "2020-01-01")])
        #expect(UpNext.nextAiring(in: aired, corrected: [:], now: now, calendar: calendar) == nil)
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

struct SeasonSegmentTests {
    @Test func aSegmentKeepsWhatItWasGiven() {
        let segment = SeasonSegment(seasonNumber: 2, watched: 3, total: 10)
        #expect(segment.seasonNumber == 2)
        #expect(segment.watched == 3)
        #expect(segment.total == 10)
    }
}
