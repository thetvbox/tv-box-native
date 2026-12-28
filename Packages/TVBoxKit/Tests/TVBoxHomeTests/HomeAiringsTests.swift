import Foundation
import Testing
import TVBoxData
@testable import TVBoxHome
import TVBoxTestSupport

@MainActor
struct HomeAiringsTests {
    private let harness = HomeHarness()

    private func airings(_ model: HomeModel) async throws -> [AiringEpisode]? {
        await model.allAirings(try #require(model.airings))
    }

    /// Finishes The Bear, whose last episode aired in 2023.
    private func finishTheBear() {
        for (season, episode) in [(1, 2), (2, 1), (2, 2), (2, 3)] {
            harness.watch(HomeHarness.bear, "The Bear", season: season, episode: episode, at: "2026-04-02T20:00:00Z")
        }
        harness.summarize()
    }

    private func bearReturns(on day: String?, episodes: Int) {
        harness.tmdb.configure { answers in
            answers.details[HomeHarness.bear] = TmdbFixtures.showDetail(
                id: HomeHarness.bear, name: "The Bear",
                seasons: [
                    TmdbFixtures.seasonSummary(number: 2, episodes: 1),
                    TmdbFixtures.seasonSummary(number: 3, episodes: 2, airDate: day)
                ],
                episodes: episodes
            )
            answers.seasons[HomeHarness.bear]?[3] = TmdbFixtures.seasonDetail(season: 3, episodes: [
                TmdbFixtures.episode(season: 3, number: 1, airDate: "2026-06-24"),
                TmdbFixtures.episode(season: 3, number: 2, airDate: "2026-07-01")
            ])
        }
    }

    @Test func nothingIsKnownUntilHomeHasReadItsShows() async {
        let model = harness.model()
        #expect(model.airings == nil)
    }

    @Test func aShowInProgressHasItsEpisodesToCome() async throws {
        let model = await harness.loadedModel()

        let airings = try #require(await airings(model))

        #expect(airings.map(\.show.id) == [HomeHarness.severance])
        #expect(airings.first?.season == 2)
        #expect(airings.first?.number == 2)
        #expect(airings.first?.day == DataFixtures.date("2026-06-20T00:00:00Z"))
    }

    @Test(arguments: [("2026-06-24", 5), ("2026-05-01", 7)])
    func aFinishedShowComingBackIsAmongThem(day: String, episodes: Int) async throws {
        finishTheBear()
        bearReturns(on: day, episodes: episodes)
        let model = await harness.loadedModel()

        let returning = try #require(await airings(model)).filter { $0.show.id == HomeHarness.bear }

        #expect(returning.map(\.season) == [3, 3])
        #expect(returning.map(\.number) == [1, 2])
    }

    @Test func aFinishedShowWithNothingNewOrWhoseSeasonCantBeReadHasNone() async throws {
        finishTheBear()
        let over = await harness.loadedModel()
        #expect(try await airings(over)?.map(\.show.id) == [HomeHarness.severance])

        bearReturns(on: "2026-06-24", episodes: 5)
        harness.tmdb.configure { $0.seasons[HomeHarness.bear] = [:] }
        let unread = await harness.loadedModel()
        #expect(try await airings(unread)?.map(\.show.id) == [HomeHarness.severance])
    }

    @Test func aFinishedShowWithNoSeasonsHasNone() async throws {
        finishTheBear()
        harness.tmdb.configure { $0.details[HomeHarness.bear] = TmdbFixtures.showDetail(id: HomeHarness.bear, name: "The Bear") }
        let model = await harness.loadedModel()
        #expect(try await airings(model)?.map(\.show.id) == [HomeHarness.severance])
    }

    @Test func withoutAConnectionNothingIsKnownRatherThanNothingComing() async throws {
        harness.tmdb.configure { $0.details = [:] }
        let model = await harness.loadedModel()
        #expect(model.airings == nil)
    }

    @Test func finishedShowsThatCantBeReadLeaveTheAnswerUnknown() async {
        let airings = HomeAirings(inProgress: [], finished: [FinishedShow(id: HomeHarness.bear, watched: 5)])
        harness.tmdb.configure { $0.failure = .requestFailed(status: 500) }
        let model = harness.model()
        #expect(await model.allAirings(airings) == nil)
        #expect(await model.allAirings(HomeAirings(inProgress: [], finished: [])) == [])
    }
}
