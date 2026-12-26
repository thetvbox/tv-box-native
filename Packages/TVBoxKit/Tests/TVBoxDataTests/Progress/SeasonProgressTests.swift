import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct SeasonProgressTests {
    /// The seasons the app tracks of a show with these episode counts, in the order written.
    private func seasons(_ counts: KeyValuePairs<Int, Int>) -> [TmdbSeasonSummary] {
        let summaries = counts.map { TmdbFixtures.seasonSummary(number: $0.key, episodes: $0.value) }
        return TmdbFixtures.showDetail(id: 1, seasons: summaries).trackedSeasons
    }

    @Test func countsWatchedEpisodesPerSeason() {
        let rows = [
            DataFixtures.episode(show: 1, season: 1, episode: 1),
            DataFixtures.episode(show: 1, season: 1, episode: 2),
            DataFixtures.episode(show: 1, season: 2, episode: 1)
        ]
        #expect(SeasonProgressCalculator.countWatchedBySeason(rows) == [1: 2, 2: 1])
    }

    @Test func theCurrentSeasonIsTheFirstNotFullyWatched() throws {
        let progress = try #require(SeasonProgressCalculator.compute(seasons: seasons([1: 10, 2: 8, 3: 6]), watchedBySeason: [1: 10, 2: 3]))

        #expect(progress.currentSeasonNumber == 2)
        #expect(progress.segments[1] == SeasonSegment(seasonNumber: 2, watched: 3, total: 8))
        #expect(progress.segments.map(\.seasonNumber) == [1, 2, 3])
    }

    @Test func whenEverythingIsWatchedTheCurrentSeasonIsTheLast() throws {
        let progress = try #require(SeasonProgressCalculator.compute(seasons: seasons([1: 2, 2: 2]), watchedBySeason: [1: 2, 2: 2]))
        #expect(progress.currentSeasonNumber == 2)
    }

    @Test func specialsAndEmptySeasonsAreLeftOut() throws {
        let progress = try #require(SeasonProgressCalculator.compute(seasons: seasons([0: 5, 1: 4, 2: 0]), watchedBySeason: [:]))
        #expect(progress.segments.map(\.seasonNumber) == [1])
    }

    @Test func watchedIsCappedAtTheSeasonsLength() throws {
        let progress = try #require(SeasonProgressCalculator.compute(seasons: seasons([1: 3]), watchedBySeason: [1: 9]))
        #expect(progress.segments.first?.watched == 3)
    }

    @Test func seasonsAreSortedByNumber() throws {
        let progress = try #require(SeasonProgressCalculator.compute(seasons: seasons([3: 1, 1: 1, 2: 1]), watchedBySeason: [:]))
        #expect(progress.segments.map(\.seasonNumber) == [1, 2, 3])
    }

    @Test func noRealSeasonsMeansNoProgress() {
        #expect(SeasonProgressCalculator.compute(seasons: [], watchedBySeason: [:]) == nil)
        #expect(SeasonProgressCalculator.compute(seasons: seasons([0: 3]), watchedBySeason: [:]) == nil)
    }

    @Test func aSegmentKnowsHowFarThroughItIs() {
        let segment = SeasonSegment(seasonNumber: 2, watched: 3, total: 10)
        #expect(segment.seasonNumber == 2)
        #expect(segment.fraction == 0.3)
        #expect(!segment.isComplete)
        #expect(SeasonSegment(seasonNumber: 1, watched: 8, total: 8).isComplete)
    }

    @Test func aSeasonWithNoEpisodesIsNeitherStartedNorComplete() {
        let empty = SeasonSegment(seasonNumber: 3, watched: 0, total: 0)
        #expect(empty.fraction == 0)
        #expect(!empty.isComplete)
    }
}
