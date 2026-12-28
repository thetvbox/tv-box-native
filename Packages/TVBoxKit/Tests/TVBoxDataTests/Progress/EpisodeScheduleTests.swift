import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

/// Real disagreements between TMDB and TVmaze, as they stood on December 28, 2026, and the dates the networks gave.
struct EpisodeScheduleTests {
    private func listed(_ number: Int, _ day: String?, _ name: String? = nil) -> TmdbEpisode {
        TmdbFixtures.episode(season: 2, number: number, airDate: day, name: name)
    }

    /// A season's episodes by number, each with TVmaze's day and name.
    private func schedule(_ rows: [Int: (day: String, title: String?)]) -> EpisodeSchedule {
        EpisodeSchedule(entries: Dictionary(uniqueKeysWithValues: rows.map { number, row in
            (EpisodeKey(season: 2, episode: number), EpisodeSchedule.Entry(day: row.day, title: row.title))
        }))
    }

    private func days(_ schedule: EpisodeSchedule, _ episodes: [TmdbEpisode], in zone: String = "America/New_York") -> [Int: String] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone) ?? .gmt
        let days = schedule.days(for: episodes, calendar: calendar)
        return Dictionary(uniqueKeysWithValues: days.map { ($0.key.episode, $0.value) })
    }

    @Test func sticksFinaleIsOnTheDayAppleGivesNotTmdbsDayBefore() {
        let stick = schedule([9: ("2026-12-23", "Let 'er Rip"), 10: ("2026-12-30", "Like Nobody's Watching")])
        let tmdb = [listed(9, "2026-12-22", "Let 'er Rip"), listed(10, "2026-12-29", "Like Nobody's Watching")]
        #expect(days(stick, tmdb) == [9: "2026-12-23", 10: "2026-12-30"])
        #expect(days(stick, tmdb, in: "Asia/Shanghai") == [9: "2026-12-23", 10: "2026-12-30"])
        #expect(days(stick, tmdb, in: "Pacific/Honolulu") == [9: "2026-12-23", 10: "2026-12-30"])
    }

    @Test func aStreamersFridayComesBeforeItsChannelsSunday() {
        let dexter = schedule([10: ("2027-01-01", "Now You See Me")])
        #expect(days(dexter, [listed(10, "2027-01-03", "Now You See Me")]) == [10: "2027-01-01"])
    }

    @Test func aSeasonOutAllAtOnceIsKnownByItsNamesHoweverFarApartTheDates() {
        let sweetpea = schedule([6: ("2026-11-26", "Nobody’s Perfect")])
        #expect(days(sweetpea, [listed(6, "2026-12-31", "Nobody's Perfect")]) == [6: "2026-11-26"])
    }

    @Test func aNameHeldInsideTheOtherIsTheSameEpisode() {
        let witches = schedule([1: ("2026-12-21", "Witch City")])
        #expect(days(witches, [listed(1, "2026-12-30", "Salem Coven: Witch City")]) == [1: "2026-12-21"])
    }

    @Test func anEpisodeNumberedDifferentlyIsntMistakenForAnother() {
        let kiff = schedule([1: ("2026-10-06", "The Scream Writer")])
        #expect(days(kiff, [listed(1, "2027-01-20", "Episode 1")]).isEmpty)

        let offByOne = schedule([2: ("2026-12-10", "First"), 3: ("2026-12-17", "Second")])
        let tmdb = [listed(1, "2026-12-09", "First"), listed(2, "2026-12-16", "Second")]
        #expect(days(offByOne, tmdb) == [1: "2026-12-10", 2: "2026-12-17"])

        let unalike = schedule([4: ("2026-12-17", "Something Else")])
        #expect(days(unalike, [listed(4, "2026-12-10", "A Name of Its Own")]).isEmpty)
    }

    @Test func namesUsedTwiceInASeasonTellNothing() {
        let twice = schedule([1: ("2026-12-01", "Finals"), 2: ("2026-12-08", "Finals")])
        #expect(days(twice, [listed(2, "2026-12-08", "Finals")]) == [2: "2026-12-08"])
    }

    @Test func aSeasonTmdbHasADayEarlyIsADayEarlyForEpisodesNotListedYetToo() {
        let innocent = schedule([1: ("2027-02-19", "TBA")])
        let tmdb = [
            listed(1, "2027-02-18", "Episode 1"), listed(2, "2027-02-18", "Episode 2"),
            listed(3, "2027-02-25", "Episode 3"), listed(4, nil)
        ]
        #expect(days(innocent, tmdb) == [1: "2027-02-19", 2: "2027-02-19", 3: "2027-02-26"])
    }

    @Test func aSeasonWhoseDatesMoveUnevenlyMovesOnlyWhatIsListed() {
        let uneven = schedule([1: ("2026-12-02", nil), 2: ("2026-12-08", nil)])
        let tmdb = [listed(1, "2026-12-01"), listed(2, "2026-12-08"), listed(3, "2026-12-15")]
        #expect(days(uneven, tmdb) == [1: "2026-12-02", 2: "2026-12-08"])
        let far = schedule([1: ("2026-12-08", nil)])
        #expect(days(far, [listed(1, "2026-12-01"), listed(2, "2026-12-08")]) == [1: "2026-12-08"])
    }

    @Test func aChannelsNightInNewYorkIsTheNextDayFurtherEast() {
        let late = EpisodeSchedule(entries: [
            EpisodeKey(season: 2, episode: 1): .init(day: "2026-12-29", moment: DataFixtures.date("2026-12-30T02:00:00Z"), title: nil)
        ])
        #expect(days(late, [listed(1, "2026-12-29")]) == [1: "2026-12-29"])
        #expect(days(late, [listed(1, "2026-12-29")], in: "Europe/London") == [1: "2026-12-30"])
        #expect(days(late, [listed(1, "2026-12-29")], in: "Asia/Shanghai") == [1: "2026-12-30"])
        #expect(days(late, [listed(1, "2026-12-29")], in: "America/Los_Angeles") == [1: "2026-12-29"])
        let next = [listed(1, "2026-12-29"), listed(2, "2027-01-05")]
        #expect(days(late, next, in: "Asia/Shanghai") == [1: "2026-12-30"], "an episode without a time keeps its day")
    }

    @Test func withNothingListedNothingMoves() {
        #expect(EpisodeSchedule().days(for: [listed(1, "2026-12-01")]).isEmpty)
        #expect(days(schedule([1: ("soon", nil)]), [listed(1, "2026-12-01")]).isEmpty)
        #expect(AirDates.moved("soon", by: 1) == nil)
    }

    private let now = DataFixtures.date("2026-12-30T15:00:00Z")

    private func airing(last: TmdbAiring? = nil, next: TmdbAiring? = nil) -> Set<Int> {
        TmdbFixtures.showDetail(id: 1, lastAiring: last, nextAiring: next).airingSeasons(now: now, calendar: .utc)
    }

    @Test func theSeasonsAiringAreTheNextOnesAndAnyJustOutSinceTmdbMovesOnEarly() {
        #expect(airing(next: TmdbFixtures.airing(season: 2, number: 10, on: "2026-12-29")) == [2])
        #expect(airing(last: TmdbFixtures.airing(season: 2, number: 10, on: "2026-12-29")) == [2])
        #expect(airing(last: TmdbFixtures.airing(season: 2, number: 10, on: "2026-10-01")).isEmpty)
        #expect(airing(last: TmdbFixtures.airing(season: 2, number: 10, on: nil)).isEmpty)
        #expect(airing(next: TmdbFixtures.airing(season: 3, number: 1, on: nil)).isEmpty)
        #expect(airing(next: TmdbFixtures.airing(season: 0, number: 4, on: "2027-01-01")).isEmpty)
        #expect(airing().isEmpty)
    }

    @Test func anAiringIsNumberedAsTheStreamerNumbersIt() {
        let show = TmdbFixtures.showDetail(
            id: 1, seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 10)],
            lastAiring: TmdbFixtures.airing(season: 1, number: 4, on: "2026-12-22"),
            nextAiring: TmdbFixtures.airing(season: 1, number: 7, on: "2026-12-29")
        )
        let split = SeasonSplits.split(show, using: [SeasonSplit(tmdbSeason: 1, partSizes: [5, 5])])
        #expect(split.lastAiring == TmdbFixtures.airing(season: 1, number: 4, on: "2026-12-22"))
        #expect(split.nextAiring == TmdbFixtures.airing(season: 2, number: 2, on: "2026-12-29"))
    }
}
