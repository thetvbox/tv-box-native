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

    private func bearReturns(last: TmdbAiring? = nil, next: TmdbAiring? = nil) {
        harness.tmdb.configure { answers in
            answers.details[HomeHarness.bear] = TmdbFixtures.showDetail(
                id: HomeHarness.bear, name: "The Bear",
                seasons: [
                    TmdbFixtures.seasonSummary(number: 2, episodes: 1),
                    TmdbFixtures.seasonSummary(number: 3, episodes: 2)
                ],
                lastAiring: last, nextAiring: next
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

    @Test func aFinishedShowComingBackIsAmongThem() async throws {
        finishTheBear()
        bearReturns(next: TmdbFixtures.airing(season: 3, number: 1, on: "2026-06-24"))
        let model = await harness.loadedModel()

        let returning = try #require(await airings(model)).filter { $0.show.id == HomeHarness.bear }

        #expect(returning.map(\.season) == [3, 3])
        #expect(returning.map(\.number) == [1, 2])
    }

    @Test func aFinishedShowComingBackIsInAiringSoonAndNowhereElse() async throws {
        finishTheBear()
        bearReturns(next: TmdbFixtures.airing(season: 3, number: 1, on: "2026-06-24"))
        let model = await harness.loadedModel()

        let premiere = try #require(model.sections.upcoming.first { $0.showID == HomeHarness.bear })
        #expect(premiere.occasion == .premiere)
        #expect(premiere.episodesBefore == 0)
        #expect(model.sections.airingCards.contains { $0.id == HomeHarness.bear })
        #expect(!model.cards.contains { $0.id == HomeHarness.bear })
        #expect(!model.sections.waiting.contains { $0.id == HomeHarness.bear })

        await model.hide(showID: HomeHarness.bear)
        #expect(!model.sections.upcoming.contains { $0.showID == HomeHarness.bear })
    }

    @Test func aFinishedShowWithNothingComingIsntInAiringSoon() async {
        finishTheBear()
        let model = await harness.loadedModel()
        #expect(!model.sections.airingCards.contains { $0.id == HomeHarness.bear })
    }

    @Test func aFinishedShowWithNothingNewOrWhoseSeasonCantBeReadHasNone() async throws {
        finishTheBear()
        let over = await harness.loadedModel()
        #expect(try await airings(over)?.map(\.show.id) == [HomeHarness.severance])

        bearReturns(next: TmdbFixtures.airing(season: 3, number: 1, on: "2026-06-24"))
        harness.tmdb.configure { $0.seasons[HomeHarness.bear] = [:] }
        let unread = await harness.loadedModel()
        #expect(try await airings(unread)?.map(\.show.id) == [HomeHarness.severance])
    }

    @Test func withoutAConnectionNothingIsKnownRatherThanNothingComing() async throws {
        harness.tmdb.configure { $0.details = [:] }
        let model = await harness.loadedModel()
        #expect(model.airings == nil)
    }

    @Test func finishedShowsThatCantBeReadLeaveTheAnswerUnknown() async {
        let airings = HomeAirings(inProgress: [], finished: [HomeHarness.bear])
        harness.tmdb.configure { $0.failure = .requestFailed(status: 500) }
        let model = harness.model()
        #expect(await model.allAirings(airings) == nil)
        #expect(await model.allAirings(HomeAirings(inProgress: [], finished: [])) == [])
    }
}
