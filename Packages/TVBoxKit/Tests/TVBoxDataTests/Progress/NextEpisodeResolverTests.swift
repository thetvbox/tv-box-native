import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct NextEpisodeResolverTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 13)) ?? .now
    }

    private func makeTmdb(episodes: [TmdbEpisode], withDetail: Bool = true) -> FakeTmdbService {
        let tmdb = FakeTmdbService()
        tmdb.configure {
            $0.seasons[1] = [1: TmdbFixtures.seasonDetail(episodes: episodes)]
            if withDetail { $0.details[1] = TmdbFixtures.showDetail(id: 1) }
        }
        return tmdb
    }

    private func makeResolver(
        tmdb: FakeTmdbService,
        tvmaze: FakeTvmazeService = FakeTvmazeService(),
        splits: [Int: [SeasonSplit]] = [:]
    ) -> NextEpisodeResolver {
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: tvmaze, splits: FakeSeasonSplitBackend(splits: splits))
        return NextEpisodeResolver(catalog: catalog, tvmaze: tvmaze)
    }

    @Test func findsTheNextUnairedEpisode() async throws {
        let tmdb = makeTmdb(episodes: [
            TmdbFixtures.episode(number: 1, airDate: "2026-06-01"),
            TmdbFixtures.episode(number: 2, airDate: "2026-06-20")
        ])
        let resolver = makeResolver(tmdb: tmdb)

        let next = try await resolver.nextEpisode(showID: 1, seasonNumber: 1, now: now, calendar: calendar)

        #expect(next?.seasonNumber == 1)
        #expect(next?.episodeNumber == 2)
        #expect(next?.airDate == "2026-06-20")
    }

    @Test func usesTvmazesCorrectedDate() async throws {
        let tmdb = makeTmdb(episodes: [TmdbFixtures.episode(number: 1, airDate: "2026-06-01")])
        let tvmaze = FakeTvmazeService(corrections: [EpisodeKey(season: 1, episode: 1): "2026-07-04"])
        let resolver = makeResolver(tmdb: tmdb, tvmaze: tvmaze)

        let next = try await resolver.nextEpisode(showID: 1, seasonNumber: 1, now: now, calendar: calendar)

        #expect(next?.airDate == "2026-07-04")
    }

    @Test func aFullyAiredSeasonHasNoNextEpisode() async throws {
        let tmdb = makeTmdb(episodes: [TmdbFixtures.episode(number: 1, airDate: "2026-06-01")])
        let resolver = makeResolver(tmdb: tmdb)

        #expect(try await resolver.nextEpisode(showID: 1, seasonNumber: 1, now: now, calendar: calendar) == nil)
    }

    @Test func aMissingShowDetailJustMeansNoCorrections() async throws {
        let tmdb = makeTmdb(episodes: [TmdbFixtures.episode(number: 1, airDate: "2026-06-20")], withDetail: false)
        let resolver = makeResolver(tmdb: tmdb)

        #expect(try await resolver.nextEpisode(showID: 1, seasonNumber: 1, now: now, calendar: calendar)?.episodeNumber == 1)
    }

    @Test func aFailedSeasonLookupThrows() async {
        let resolver = makeResolver(tmdb: FakeTmdbService())

        await #expect(throws: DataError.notFound) {
            try await resolver.nextEpisode(showID: 1, seasonNumber: 1, now: now, calendar: calendar)
        }
    }

    @Test func theDefaultsUseTheCurrentTimeAndCalendar() async throws {
        let tmdb = makeTmdb(episodes: [TmdbFixtures.episode(number: 1, airDate: "2999-01-01")])
        let resolver = makeResolver(tmdb: tmdb)

        #expect(try await resolver.nextEpisode(showID: 1, seasonNumber: 1)?.airDate == "2999-01-01")
    }

    @Test func aSplitSeasonIsReadInTheStreamersNumbering() async throws {
        let tmdb = makeTmdb(episodes: (1 ... 10).map { TmdbFixtures.episode(number: $0, airDate: $0 < 8 ? "2026-06-01" : "2026-06-20") })
        let resolver = makeResolver(tmdb: tmdb, splits: [1: [SeasonSplit(tmdbSeason: 1, partSizes: [5, 5])]])

        let next = try await resolver.nextEpisode(showID: 1, seasonNumber: 2, now: now, calendar: calendar)

        #expect(next?.seasonNumber == 2)
        #expect(next?.episodeNumber == 3)
        #expect(tmdb.seasonCalls == [1])
    }
}
