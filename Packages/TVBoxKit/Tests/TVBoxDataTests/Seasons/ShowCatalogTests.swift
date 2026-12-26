import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

struct ShowCatalogTests {
    private let lupin = [SeasonSplit(tmdbSeason: 1, partSizes: [5, 5])]
    private let showID = 96_677

    private func lupinTmdb() -> FakeTmdbService {
        let tmdb = FakeTmdbService()
        let episodes = (1 ... 10).map { TmdbFixtures.episode(number: $0, airDate: "2021-01-08") }
        tmdb.configure {
            $0.details[showID] = TmdbFixtures.showDetail(
                id: showID,
                seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 10), TmdbFixtures.seasonSummary(number: 2, episodes: 7)]
            )
            $0.seasons[showID] = [1: TmdbFixtures.seasonDetail(season: 1, episodes: episodes)]
        }
        return tmdb
    }

    private func catalog(
        tmdb: FakeTmdbService? = nil,
        splits: FakeSeasonSplitBackend = FakeSeasonSplitBackend(),
        sizes: [Int]? = nil,
        clock: TestClock = TestClock()
    ) -> ShowCatalog {
        ShowCatalog(tmdb: tmdb ?? lupinTmdb(), tvmaze: FakeTvmazeService(seasonSizes: sizes), splits: splits, now: { clock.now })
    }

    @Test func aShowComesBackInTheStreamersNumbering() async throws {
        let show = try await catalog(splits: FakeSeasonSplitBackend(splits: [showID: lupin])).showDetail(id: showID)
        #expect(show.seasons.map(\.seasonNumber) == [1, 2, 3])
        #expect(show.numberOfSeasons == 3)
    }

    @Test func aSeasonIsCutFromTheTmdbSeasonItLivesIn() async throws {
        let tmdb = lupinTmdb()
        let season = try await catalog(tmdb: tmdb, splits: FakeSeasonSplitBackend(splits: [showID: lupin]))
            .seasonDetail(showID: showID, seasonNumber: 2)

        #expect(tmdb.seasonCalls == [1])
        #expect(season.seasonNumber == 2)
        #expect(season.episodes.map(\.episodeNumber) == [1, 2, 3, 4, 5])
    }

    @Test func splitsAreReadOnceAndKeptForAFewMinutes() async throws {
        let backend = FakeSeasonSplitBackend(splits: [showID: lupin])
        let clock = TestClock()
        let catalog = catalog(splits: backend, clock: clock)

        _ = try await catalog.splits(showID: showID)
        clock.advance(by: DataLimits.seasonSplitCacheSeconds - 1)
        _ = try await catalog.splits(showID: showID)
        #expect(backend.singleReads == [showID])

        clock.advance(by: 1)
        _ = try await catalog.splits(showID: showID)
        #expect(backend.singleReads == [showID, showID])
    }

    @Test func aFailedSplitReadThrowsAndIsAskedAgainNextTime() async throws {
        let backend = FakeSeasonSplitBackend(splits: [showID: lupin])
        backend.fail(with: .notFound)
        let catalog = catalog(splits: backend)

        await #expect(throws: DataError.notFound) { try await catalog.showDetail(id: showID) }
        backend.fail(with: nil)
        #expect(try await catalog.splits(showID: showID) == lupin)
    }

    @Test func aListOfShowsReadsItsSplitsInOneRequest() async {
        let tmdb = lupinTmdb()
        tmdb.configure { $0.details[2] = TmdbFixtures.showDetail(id: 2, seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 3)]) }
        let backend = FakeSeasonSplitBackend(splits: [showID: lupin])

        let details = await catalog(tmdb: tmdb, splits: backend).showDetails(ids: [showID, 2, 404, showID])

        #expect(backend.bulkReads == [[2, 404, showID]])
        #expect(backend.singleReads.isEmpty)
        #expect(details[showID]?.numberOfSeasons == 3)
        #expect(details[2]?.numberOfSeasons == 1)
        #expect(details[404] == nil)
    }

    @Test func readingManyShowsTellsAShowTmdbDoesNotKnowFromOneThatFailed() async {
        let tmdb = lupinTmdb()
        let backend = FakeSeasonSplitBackend(splits: [showID: lupin])

        let known = await catalog(tmdb: tmdb, splits: backend).readDetails(ids: [showID, 404])
        #expect(known.details[showID] != nil)
        #expect(known.failed.isEmpty)

        tmdb.configure { $0.thrown = URLError(.timedOut) }
        let offline = await catalog(tmdb: tmdb, splits: backend).readDetails(ids: [showID])
        #expect(offline.failed == [showID])
    }

    @Test func aFailedBulkReadFallsBackToOneReadPerShow() async {
        let backend = FakeSeasonSplitBackend(splits: [showID: lupin])
        backend.failBulkReads(with: .notFound)

        let details = await catalog(splits: backend).showDetails(ids: [showID])

        #expect(backend.bulkReads == [[showID]])
        #expect(details[showID]?.numberOfSeasons == 3)
        #expect(backend.singleReads == [showID])
    }

    @Test func prefetchingShowsAlreadyKeptSendsNoRequest() async throws {
        let backend = FakeSeasonSplitBackend()
        let catalog = catalog(splits: backend)
        _ = try await catalog.splits(showID: showID)
        await catalog.prefetchSplits(showIDs: [showID])
        #expect(backend.bulkReads.isEmpty)
    }

    @Test func syncingRecordsANewSplitAndForgetsTheKeptOnes() async throws {
        let backend = FakeSeasonSplitBackend()
        let catalog = catalog(splits: backend, sizes: [5, 5, 7])

        _ = try await catalog.splits(showID: showID)
        #expect(try await catalog.syncSeasonSplits(showID: showID))
        #expect(backend.recorded[showID] == lupin)
        #expect(try await catalog.splits(showID: showID) == lupin)
        #expect(backend.singleReads.count == 2)
    }

    @Test func syncingRecordsNothingWhenTheSplitIsKnownOrTvmazeAgreesOrHasNothing() async throws {
        let known = FakeSeasonSplitBackend(splits: [showID: lupin])
        #expect(try await !catalog(splits: known, sizes: [5, 5, 7]).syncSeasonSplits(showID: showID))

        let agrees = FakeSeasonSplitBackend()
        #expect(try await !catalog(splits: agrees, sizes: [10, 7]).syncSeasonSplits(showID: showID))

        let unknown = FakeSeasonSplitBackend()
        #expect(try await !catalog(splits: unknown, sizes: nil).syncSeasonSplits(showID: showID))

        #expect(known.recorded.isEmpty && agrees.recorded.isEmpty && unknown.recorded.isEmpty)
    }

    @Test func aFailedRecordingThrowsAndStillForgetsTheKeptSplits() async throws {
        let backend = FakeSeasonSplitBackend()
        backend.failRecording(with: .notFound)
        let catalog = catalog(splits: backend, sizes: [5, 5, 7])

        await #expect(throws: DataError.notFound) { try await catalog.syncSeasonSplits(showID: showID) }
        _ = try await catalog.splits(showID: showID)
        #expect(backend.singleReads.count == 2)
    }

    @Test func whatWasReadIsKnownWithoutAskingAgain() async throws {
        let tmdb = lupinTmdb()
        let logo = TmdbLogo(filePath: "/lupin.png", aspectRatio: 2.0)
        tmdb.configure { $0.logos[showID] = logo }
        let catalog = catalog(tmdb: tmdb)
        #expect(catalog.knownShow(id: showID) == nil)
        #expect(catalog.knownSeason(showID: showID, seasonNumber: 1) == nil)
        #expect(catalog.knownLogo(showID: showID) == nil)

        _ = try await catalog.showDetail(id: showID)
        _ = try await catalog.seasonDetail(showID: showID, seasonNumber: 1)
        #expect(await catalog.titleLogo(showID: showID) == logo)
        tmdb.configure { $0.failure = .notFound }

        #expect(catalog.knownShow(id: showID)?.id == showID)
        #expect(catalog.knownSeason(showID: showID, seasonNumber: 1)?.episodes.count == 10)
        #expect(await catalog.titleLogo(showID: showID) == logo)
        #expect(await catalog.titleLogo(showID: 1) == nil)
    }
}
