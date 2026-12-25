import Foundation
import Testing
import TVBoxData
import TVBoxProfile
import TVBoxTestSupport

struct DiaryLineTests {
    private func diaryLine(
        watched: [EpisodeWatched] = [],
        ratings: [ShowRating] = [],
        rewatches: [ShowRewatch] = []
    ) throws -> DiaryLine {
        let entry = try #require(DiaryBuilder.entries(ratings: ratings, watched: watched, rewatches: rewatches, calendar: .utc).first)
        return DiaryLine(entry: entry)
    }

    private func undated(_ summary: UndatedShowWatchSummary) throws -> DiaryLine {
        try DiaryLine(entry: #require(DiaryBuilder.undatedEntries([summary]).first))
    }

    private func episodes(_ numbers: [Int], season: Int = 1) -> [EpisodeWatched] {
        numbers.map { DataFixtures.episode(show: 1, season: season, episode: $0) }
    }

    @Test func oneEpisodeNamesItShortOnScreenAndInFullAloud() throws {
        let line = try diaryLine(watched: episodes([3]))

        #expect(line.text == "Watched S1, E3 · Episode 3")
        #expect(line.spoken == "Watched Season 1, Episode 3, Episode 3")
    }

    @Test func anUndatedEpisodeHasNoName() throws {
        let line = try undated(DataFixtures.undatedSummary(show: 1, seasons: [2], soleSeason: 2, soleEpisode: 5))

        #expect(line.text == "Watched S2, E5")
        #expect(line.spoken == "Watched Season 2, Episode 5")
    }

    @Test func aRunReadsAsItsFirstAndLastEpisodes() throws {
        let line = try diaryLine(watched: episodes([1, 2, 3]))

        #expect(line.text == "Watched S1, E1–3")
        #expect(line.spoken == "Watched Season 1, Episodes 1 to 3")
    }

    @Test func aGappedRunListsEachEpisode() throws {
        let line = try diaryLine(watched: episodes([1, 3]))

        #expect(line.text.hasPrefix("Watched S1, E1"))
        #expect(line.text.contains("3"))
        #expect(line.spoken.hasPrefix("Watched Season 1, Episodes 1"))
    }

    @Test func episodesAcrossSeasonsReadAsTheSeasons() throws {
        let line = try diaryLine(watched: episodes([1]) + episodes([2], season: 3))

        #expect(line.text == "Watched Seasons 1–3")
        #expect(line.spoken == "Watched Seasons 1 to 3")
    }

    @Test func aSummaryWithoutEpisodeNumbersCountsTheEpisodes() throws {
        let line = try undated(DataFixtures.undatedSummary(show: 1, count: 3, seasons: [], soleSeason: nil, soleEpisode: nil))

        #expect(line.text.hasPrefix("Watched 3 episode"))
        #expect(line.spoken == line.text)
    }

    @Test func aSummaryOfOneSeasonCountsItsEpisodes() throws {
        let line = try undated(DataFixtures.undatedSummary(show: 1, count: 3, seasons: [2], soleSeason: nil, soleEpisode: nil))

        #expect(line.text.hasPrefix("Watched 3 episode"))
        #expect(line.text.hasSuffix("of Season 2"))
        #expect(line.spoken == line.text)
    }

    @Test func ratingsAndRewatchesSaySoInOneWord() throws {
        #expect(try diaryLine(ratings: [DataFixtures.showRating(show: 1, rating: 4)]).spoken == "Rated")
        #expect(try diaryLine(rewatches: [DataFixtures.rewatch(show: 1)]).text == "Rewatched")
    }
}
