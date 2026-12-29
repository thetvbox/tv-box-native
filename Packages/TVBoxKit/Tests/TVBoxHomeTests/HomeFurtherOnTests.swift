import Foundation
import Testing
import TVBoxData
@testable import TVBoxHome
import TVBoxTestSupport

/// Watching season 1 of a show whose season 2 is still coming out, as Stick was on December 28, 2026.
@MainActor
struct HomeFurtherOnTests {
    private static let stick = 40
    private let harness = HomeHarness()

    init() {
        harness.watched.episodes = []
        harness.started.rows = []
        for number in 1...2 { harness.watch(Self.stick, "Stick", season: 1, episode: number, at: "2026-12-27T20:00:00Z") }
        harness.summarize()
        harness.clock.move(to: DataFixtures.date("2026-12-28T17:00:00Z"))
        air(next: TmdbFixtures.airing(season: 2, number: 2, on: "2026-12-29"))
    }

    private func air(last: TmdbAiring? = nil, next: TmdbAiring? = nil, finale: String = "2026-12-29") {
        harness.tmdb.configure { answers in
            answers.details[Self.stick] = TmdbFixtures.showDetail(
                id: Self.stick, name: "Stick",
                seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 3), TmdbFixtures.seasonSummary(number: 2, episodes: 2)],
                episodes: 5, lastAiring: last, nextAiring: next
            )
            answers.seasons[Self.stick] = [
                1: TmdbFixtures.seasonDetail(season: 1, episodes: (1...3).map {
                    TmdbFixtures.episode(season: 1, number: $0, airDate: "2025-06-04")
                }),
                2: TmdbFixtures.seasonDetail(season: 2, episodes: [
                    TmdbFixtures.episode(season: 2, number: 1, airDate: "2026-12-22"),
                    TmdbFixtures.episode(season: 2, number: 2, airDate: finale, isFinale: true)
                ])
            ]
        }
        harness.corrections = [
            EpisodeKey(season: 2, episode: 1): "2026-12-23", EpisodeKey(season: 2, episode: 2): "2026-12-30"
        ]
    }

    @Test func itsNextEpisodeIsInContinueWatchingAndTheOneOnItsWayInAiringSoonOnTheRightDay() async {
        let model = await harness.loadedModel()

        #expect(model.sections.continueWatching.first?.readyEpisode?.key == EpisodeKey(season: 1, episode: 3))
        #expect(model.sections.upcoming.map(\.episode.key) == [EpisodeKey(season: 2, episode: 2)])
        #expect(model.sections.upcoming.first?.day == DataFixtures.date("2026-12-30T00:00:00Z"))
        #expect(model.sections.upcoming.first?.occasion == .finale)
        #expect(model.sections.upcoming.first?.episodesBefore == 2, "one left of season 1 and the first of season 2")
        #expect(model.sections.airingDays.map(\.episodes) == [model.sections.upcoming])
        #expect(model.sections.waiting.isEmpty)
        #expect(model.airings?.inProgress.map(\.number) == [2])
        #expect(model.airings?.inProgress.first?.day == DataFixtures.date("2026-12-30T00:00:00Z"))
    }

    @Test func itSaysWhereItsOwnSeasonComesOut() async {
        harness.tmdb.configure { answers in
            answers.seasonProviders[Self.stick] = [2: TmdbFixtures.watchProviders(
                showID: Self.stick, regions: [HomeHarness.region: ["flatrate": [TmdbFixtures.provider(350, "Apple TV+")]]]
            )]
        }
        let model = await harness.loadedModel()
        #expect(model.sections.upcoming.first?.provider?.name == "Apple TV+")
    }

    @Test func aCardSaysWhereTheSeasonInProgressStreamsAndElseWhereTheShowDoes() async {
        func on(_ id: Int, _ name: String) -> TmdbWatchProviders {
            TmdbFixtures.watchProviders(showID: Self.stick, regions: [HomeHarness.region: ["flatrate": [TmdbFixtures.provider(id, name)]]])
        }
        harness.tmdb.configure { $0.providers[Self.stick] = on(8, "Netflix") }
        #expect(await harness.loadedModel().cards.first?.provider?.name == "Netflix", "no season is listed on its own")

        harness.tmdb.configure { $0.seasonProviders[Self.stick] = [1: on(531, "Paramount Plus"), 2: on(350, "Apple TV+")] }
        let model = await harness.loadedModel()
        #expect(model.cards.first?.provider?.name == "Paramount Plus")
        #expect(model.sections.upcoming.first?.provider?.name == "Apple TV+")
    }

    @Test func onTheDayItselfItIsStillThereThoughTmdbCallsItAired() async {
        harness.clock.move(to: DataFixtures.date("2026-12-30T17:00:00Z"))
        air(last: TmdbFixtures.airing(season: 2, number: 2, on: "2026-12-29"))
        let model = await harness.loadedModel()
        #expect(model.sections.upcoming.map(\.episode.key) == [EpisodeKey(season: 2, episode: 2)])

        harness.clock.move(to: DataFixtures.date("2026-12-31T17:00:00Z"))
        #expect(model.sections.upcoming.isEmpty)
        #expect(model.airings?.inProgress.isEmpty == true)
    }

    @Test func oneMoreThanTwoWeeksOffWaitsItsTurnButIsPlannedFor() async {
        air(next: TmdbFixtures.airing(season: 2, number: 2, on: "2027-01-20"), finale: "2027-01-20")
        harness.corrections = [:]
        let model = await harness.loadedModel()
        #expect(model.sections.upcoming.isEmpty)
        #expect(model.airings?.inProgress.map(\.number) == [2])
    }

    @Test func aSeasonFurtherOnThatCantBeReadLeavesTheCardAsItWas() async {
        harness.tmdb.configure { $0.seasons[Self.stick]?[2] = nil }
        let model = await harness.loadedModel()
        #expect(model.cards.first?.failedToLoad == false)
        #expect(model.cards.first?.readyEpisode?.episodeNumber == 3)
        #expect(model.sections.upcoming.isEmpty)
    }
}
