import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct DiaryBuilderTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    private func entries(
        ratings: [ShowRating] = [],
        watched: [EpisodeWatched] = [],
        rewatches: [ShowRewatch] = []
    ) -> [DiaryEntry] {
        DiaryBuilder.entries(ratings: ratings, watched: watched, rewatches: rewatches, calendar: calendar)
    }

    private func episode(_ number: Int, season: Int = 1, show: Int = 1, at: String = "2026-03-01T20:00:00Z") -> EpisodeWatched {
        DataFixtures.episode(show: show, season: season, episode: number, at: at)
    }

    @Test func oneEpisodeKeepsItsKeyAndName() throws {
        let entry = try #require(entries(watched: [episode(3)]).first)

        #expect(entry.kind == .watched)
        #expect(entry.episodeCount == 1)
        #expect(entry.episodes == .single(EpisodeKey(season: 1, episode: 3), name: "Episode 3"))
        #expect(entry.at == DataFixtures.date("2026-03-01T20:00:00Z"))
    }

    @Test func episodesOnTheSameDayFormOneEntryUsingTheLatestTime() throws {
        let rows = [episode(1, at: "2026-03-01T18:00:00Z"), episode(2, at: "2026-03-01T21:00:00Z"), episode(3, at: "2026-03-01T19:00:00Z")]
        let result = entries(watched: rows)

        #expect(result.count == 1)
        #expect(result.first?.episodeCount == 3)
        #expect(result.first?.at == DataFixtures.date("2026-03-01T21:00:00Z"))
        #expect(result.first?.episodes == .range(season: 1, first: 1, last: 3))
    }

    @Test func aShortGappedRunIsListed() throws {
        let entry = try #require(entries(watched: [episode(1), episode(3), episode(6)]).first)
        #expect(entry.episodes == .scattered(season: 1, episodes: [1, 3, 6]))
    }

    @Test func aLongGappedRunFallsBackToTheSeason() throws {
        let entry = try #require(entries(watched: [episode(1), episode(3), episode(5), episode(7), episode(9)]).first)
        #expect(entry.episodes == .seasons(first: 1, last: 1))
    }

    @Test func severalSeasonsSpanFirstToLast() throws {
        let entry = try #require(entries(watched: [episode(1, season: 3), episode(1, season: 1)]).first)
        #expect(entry.episodes == .seasons(first: 1, last: 3))
    }

    @Test func differentDaysAndShowsGetTheirOwnEntriesNewestFirst() {
        let result = entries(watched: [
            episode(1, show: 1, at: "2026-03-01T20:00:00Z"),
            episode(1, show: 1, at: "2026-03-02T20:00:00Z"),
            episode(1, show: 2, at: "2026-03-01T22:00:00Z")
        ])
        #expect(result.map(\.showID) == [1, 2, 1])
        #expect(Set(result.map(\.id)).count == 3)
    }

    @Test func episodesWithoutARealDateAreLeftOut() {
        let rows = [DataFixtures.episode(show: 1, unknown: true)]
        #expect(entries(watched: rows).isEmpty)
    }

    @Test func aRatingOnTheSameDayJoinsTheWatchedEntry() throws {
        let result = entries(
            ratings: [DataFixtures.showRating(show: 1, rating: 4.5, at: "2026-03-01T23:00:00Z")],
            watched: [episode(1)]
        )

        #expect(result.count == 1)
        #expect(result.first?.rating == 4.5)
        #expect(result.first?.kind == .watched)
    }

    @Test func aRatingOnAnotherDayIsItsOwnEntry() throws {
        let result = entries(
            ratings: [DataFixtures.showRating(show: 1, rating: 3, at: "2026-04-01T10:00:00Z")],
            watched: [episode(1)]
        )

        #expect(result.map(\.kind) == [.rated, .watched])
        #expect(result.first?.rating == 3)
        #expect(result.first?.episodeCount == nil)
        #expect(result.first?.episodes == DiaryEpisodes.none)
    }

    @Test func aRewatchIsItsOwnEntry() throws {
        let result = entries(rewatches: [DataFixtures.rewatch(show: 1, at: "2026-03-05T10:00:00Z")])

        #expect(result.count == 1)
        #expect(result.first?.kind == .rewatched)
        #expect(result.first?.id.hasPrefix("rewatched-") == true)
    }

    @Test func aRatingOnARewatchDayJoinsTheRewatch() {
        let result = entries(
            ratings: [DataFixtures.showRating(show: 1, rating: 5, at: "2026-03-05T12:00:00Z")],
            rewatches: [DataFixtures.rewatch(show: 1, at: "2026-03-05T10:00:00Z")]
        )

        #expect(result.count == 1)
        #expect(result.first?.kind == .rewatched)
        #expect(result.first?.rating == 5)
    }

    @Test func aRewatchOnAWatchedDayDoesNotStealTheRating() {
        let result = entries(
            ratings: [DataFixtures.showRating(show: 1, rating: 2, at: "2026-03-01T12:00:00Z")],
            watched: [episode(1)],
            rewatches: [DataFixtures.rewatch(show: 1, at: "2026-03-01T08:00:00Z")]
        )

        #expect(result.count == 2)
        #expect(result.first { $0.kind == .watched }?.rating == 2)
        #expect(result.first { $0.kind == .rewatched }?.rating == nil)
    }

    @Test func tworewatchesOnTheSameDayStayTwoEntries() {
        let result = entries(rewatches: [
            DataFixtures.rewatch(show: 1, at: "2026-03-05T10:00:00Z"),
            DataFixtures.rewatch(show: 1, at: "2026-03-05T11:00:00Z")
        ])
        #expect(result.count == 2)
    }

    @Test func undatedEntriesCoverSeveralEpisodesBySeasonSpan() throws {
        let summary = DataFixtures.undatedSummary(show: 1, count: 12, seasons: [3, 1, 2], soleSeason: nil, soleEpisode: nil)
        let result = DiaryBuilder.undatedEntries([summary])

        let entry = try #require(result.first)
        #expect(entry.at == nil)
        #expect(entry.kind == .watched)
        #expect(entry.id == "watched-undated-1")
        #expect(entry.episodeCount == 12)
        #expect(entry.episodes == .seasons(first: 1, last: 3))
    }

    @Test func anUndatedSingleEpisodeKeepsItsKey() throws {
        let summary = DataFixtures.undatedSummary(show: 1, count: 1, seasons: [2], soleSeason: 2, soleEpisode: 5)
        let result = DiaryBuilder.undatedEntries([summary])
        #expect(result.first?.episodes == .single(EpisodeKey(season: 2, episode: 5), name: nil))
    }

    @Test func anUndatedSingleEpisodeWithoutAKeyHasNoEpisodes() throws {
        let result = DiaryBuilder.undatedEntries([DataFixtures.undatedSummary(show: 1, count: 1, soleSeason: nil, soleEpisode: nil)])
        #expect(result.first?.episodes == DiaryEpisodes.none)
    }

    @Test func undatedEntriesWithNoSeasonsHaveNoEpisodes() throws {
        let summary = DataFixtures.undatedSummary(show: 1, count: 3, seasons: [], soleSeason: nil, soleEpisode: nil)
        let result = DiaryBuilder.undatedEntries([summary])
        #expect(result.first?.episodes == DiaryEpisodes.none)
    }

    @Test func undatedEntriesAreNewestAddedThenByName() {
        let result = DiaryBuilder.undatedEntries([
            DataFixtures.undatedSummary(show: 1, name: "Zed", addedAt: "2026-01-01T00:00:00Z"),
            DataFixtures.undatedSummary(show: 2, name: "Beta", addedAt: "2026-02-01T00:00:00Z"),
            DataFixtures.undatedSummary(show: 3, name: "Alpha", addedAt: "2026-02-01T00:00:00Z")
        ])
        #expect(result.map(\.showID) == [3, 2, 1])
    }

    @Test func theDefaultCalendarIsTheCurrentOne() {
        let result = DiaryBuilder.entries(ratings: [], watched: [episode(1)], rewatches: [])
        #expect(result.count == 1)
    }
}
