import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

struct SeasonSplitsTests {
    private let lupin = [SeasonSplit(tmdbSeason: 1, partSizes: [5, 5])]

    private func season(_ number: Int, _ episodes: Int, name: String? = nil) -> TmdbSeasonSummary {
        TmdbFixtures.seasonSummary(number: number, episodes: episodes, id: 100 + number, name: name, airDate: "202\(number)-01-01")
    }

    private func lupinShow(seasons: [TmdbSeasonSummary]? = nil) -> TmdbShowDetail {
        let tmdbSeasons = seasons ?? [season(1, 10), season(2, 7, name: "Part 3"), season(3, 8, name: "Part 4")]
        return TmdbFixtures.showDetail(id: 96_677, name: "Lupin", seasons: tmdbSeasons)
    }

    private func detail(_ number: Int, episodes count: Int) -> TmdbSeasonDetail {
        let episodes = (1 ... count).map {
            TmdbFixtures.episode(season: number, number: $0, airDate: String(format: "2021-0%d-%02d", number, $0))
        }
        return TmdbFixtures.seasonDetail(season: number, episodes: episodes, id: 500 + number, airDate: "2021-01-08")
    }

    @Test func findsThatLupinsFirstTmdbSeasonIsTheStreamersFirstTwo() {
        #expect(SeasonSplits.detect(tmdbSeasons: lupinShow().seasons, streamerSeasonSizes: [5, 5, 7, 8]) == lupin)
    }

    @Test func findsNothingWhenBothNumberSeasonsTheSameWay() {
        #expect(SeasonSplits.detect(tmdbSeasons: lupinShow().seasons, streamerSeasonSizes: [10, 7, 8]).isEmpty)
    }

    @Test func ignoresSpecialsAndKeepsGoingThroughLaterSplits() {
        let seasons = [season(0, 3), season(1, 4), season(2, 9)]
        let expected = [SeasonSplit(tmdbSeason: 2, partSizes: [3, 6])]
        #expect(SeasonSplits.detect(tmdbSeasons: seasons, streamerSeasonSizes: [4, 3, 6]) == expected)
    }

    @Test func stopsWhereTheTwoDisagreeSoASeasonStillAiringIsNeverGuessed() {
        #expect(SeasonSplits.detect(tmdbSeasons: lupinShow().seasons, streamerSeasonSizes: [5, 5, 6, 8]) == lupin)
        #expect(SeasonSplits.detect(tmdbSeasons: [season(1, 10), season(2, 8)], streamerSeasonSizes: [6, 5, 4, 4]).isEmpty)
    }

    @Test func stopsAtASeasonWithNoEpisodesYet() {
        #expect(SeasonSplits.detect(tmdbSeasons: [season(1, 0), season(2, 10)], streamerSeasonSizes: [5, 5]).isEmpty)
    }

    /// The TMDB season and episode a streamer one is cut from.
    private func tmdbKey(_ key: EpisodeKey, splits: [SeasonSplit]) -> EpisodeKey {
        let part = SeasonSplits.part(forDisplaySeason: key.season, splits: splits)
        return EpisodeKey(season: part.tmdbSeason, episode: key.episode + part.episodeOffset)
    }

    @Test func mapsSplitPartsAndLaterSeasonsBothWays() {
        let cases = [(1, 1, 1, 1), (1, 5, 1, 5), (1, 6, 2, 1), (1, 10, 2, 5), (2, 3, 3, 3), (3, 8, 4, 8)]
        for (tmdbSeason, tmdbEpisode, season, episode) in cases {
            let tmdb = EpisodeKey(season: tmdbSeason, episode: tmdbEpisode)
            let display = EpisodeKey(season: season, episode: episode)
            #expect(SeasonSplits.toDisplay(tmdb, splits: lupin) == display)
            #expect(tmdbKey(display, splits: lupin) == tmdb)
        }
    }

    @Test func putsEpisodesPastASplitIntoItsLastPart() {
        #expect(SeasonSplits.toDisplay(EpisodeKey(season: 1, episode: 12), splits: lupin) == EpisodeKey(season: 2, episode: 7))
    }

    @Test func leavesSeasonsBeforeASplitAndEverythingWithoutSplitsAlone() {
        let later = [SeasonSplit(tmdbSeason: 2, partSizes: [3, 4])]
        #expect(SeasonSplits.toDisplay(EpisodeKey(season: 1, episode: 9), splits: later) == EpisodeKey(season: 1, episode: 9))
        #expect(tmdbKey(EpisodeKey(season: 3, episode: 4), splits: []) == EpisodeKey(season: 3, episode: 4))
    }

    @Test func handlesTwoSplitsInAnyOrder() {
        let splits = [SeasonSplit(tmdbSeason: 3, partSizes: [2, 2, 2])] + lupin
        #expect(SeasonSplits.toDisplay(EpisodeKey(season: 3, episode: 5), splits: splits) == EpisodeKey(season: 6, episode: 1))
        #expect(tmdbKey(EpisodeKey(season: 6, episode: 1), splits: splits) == EpisodeKey(season: 3, episode: 5))
        #expect(SeasonSplits.part(forDisplaySeason: 7, splits: splits) == SeasonPart(tmdbSeason: 4, episodeOffset: 0, size: nil))
    }

    @Test func listsLupinsFourSeasonsWithTheStreamersCountsAndPlainNames() {
        let show = SeasonSplits.split(lupinShow(), using: lupin)

        #expect(show.seasons.map(\.seasonNumber) == [1, 2, 3, 4])
        #expect(show.seasons.map(\.name) == ["Season 1", "Season 2", "Season 3", "Season 4"])
        #expect(show.seasons.map(\.episodeCount) == [5, 5, 7, 8])
        #expect(show.numberOfSeasons == 4)
        #expect(Set(show.seasons.map(\.id)).count == 4)
        #expect(show.seasons[0].airDate == "2021-01-01")
        #expect(show.seasons[1].airDate == nil)
        #expect(show.name == "Lupin")
    }

    @Test func keepsSpecialsAndLeavesAShowWithoutSplitsAlone() {
        let withSpecials = lupinShow(seasons: [season(0, 2, name: "Specials"), season(1, 10)])
        #expect(SeasonSplits.split(withSpecials, using: lupin).seasons.first == withSpecials.seasons.first)
        #expect(SeasonSplits.split(lupinShow(), using: []) == lupinShow())
    }

    @Test func givesTheLastPartWhateverTmdbAddsBeyondTheRecordedSizes() {
        let grown = lupinShow(seasons: [season(1, 11)])
        #expect(SeasonSplits.split(grown, using: lupin).seasons.map(\.episodeCount) == [5, 6])
    }

    @Test func aShrunkenSeasonNeverGivesTheLastPartANegativeCount() {
        let shrunk = lupinShow(seasons: [season(1, 4)])
        #expect(SeasonSplits.split(shrunk, using: lupin).seasons.map(\.episodeCount) == [5, 0])
    }

    @Test func cutsTheSecondPartOutOfTmdbSeasonOneAsSeasonTwo() {
        let season = SeasonSplits.split(detail(1, episodes: 10), using: lupin, displaySeason: 2)

        #expect(season.seasonNumber == 2)
        #expect(season.name == "Season 2")
        #expect(season.episodes.map(\.seasonNumber) == [2, 2, 2, 2, 2])
        #expect(season.episodes.map(\.episodeNumber) == [1, 2, 3, 4, 5])
        #expect(season.episodes.map(\.id) == [1_006, 1_007, 1_008, 1_009, 1_010])
        #expect(season.airDate == "2021-01-06")
        #expect(season.id != 501)
    }

    @Test func keepsOnlyTheFirstPartForSeasonOne() {
        let season = SeasonSplits.split(detail(1, episodes: 10), using: lupin, displaySeason: 1)
        #expect(season.episodes.map(\.episodeNumber) == [1, 2, 3, 4, 5])
    }

    @Test func renumbersALaterWholeSeasonWithoutCuttingIt() {
        let season = SeasonSplits.split(detail(3, episodes: 8), using: lupin, displaySeason: 4)

        #expect(season.seasonNumber == 4)
        #expect(season.id == 503)
        #expect(season.episodes.count == 8)
        #expect(season.episodes.first?.seasonNumber == 4)
        #expect(season.airDate == "2021-03-01")
    }

    @Test func aPartWithNoEpisodesYetHasNoAirDate() {
        let season = SeasonSplits.split(detail(1, episodes: 5), using: lupin, displaySeason: 2)
        #expect(season.episodes.isEmpty)
        #expect(season.airDate == nil)
    }

    @Test func aLaterWholeSeasonWithNoEpisodesYetKeepsItsOwnAirDate() {
        let empty = TmdbFixtures.seasonDetail(season: 3, episodes: [], id: 503, airDate: "2021-01-08")
        #expect(SeasonSplits.split(empty, using: lupin, displaySeason: 4).airDate == "2021-01-08")
    }

    @Test func aSeasonRecordedTwiceIsSplitByItsFirstRecord() {
        let twice = lupin + [SeasonSplit(tmdbSeason: 1, partSizes: [4, 6])]
        #expect(SeasonSplits.split(lupinShow(), using: twice) == SeasonSplits.split(lupinShow(), using: lupin))
    }

    @Test func aSeasonWithoutSplitsIsLeftAlone() {
        let season = detail(2, episodes: 7)
        #expect(SeasonSplits.split(season, using: [], displaySeason: 2) == season)
    }

    @Test func aRecordedSplitDecodesFromItsRow() {
        let split = DataFixtures.decode(SeasonSplit.self, ["tmdb_season": 1, "part_sizes": [5, 5]])
        #expect(split == SeasonSplit(tmdbSeason: 1, partSizes: [5, 5]))
    }
}
