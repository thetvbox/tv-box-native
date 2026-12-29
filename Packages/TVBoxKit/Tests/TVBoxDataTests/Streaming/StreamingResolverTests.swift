import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct StreamingResolverTests {
    private struct Setup {
        let resolver: StreamingResolver
        let tmdb: FakeTmdbService
        let backend: FakeStreamingOverrideBackend
    }

    private func providers(for showID: Int, flatrate: [[String: Any]]) -> TmdbWatchProviders {
        TmdbFixtures.watchProviders(showID: showID, regions: ["US": ["flatrate": flatrate]])
    }

    private func netflix(for showID: Int = 1) -> [Int: TmdbWatchProviders] {
        [showID: providers(for: showID, flatrate: [TmdbFixtures.provider(8, "Netflix")])]
    }

    private func makeSetup(
        providers: [Int: TmdbWatchProviders] = [:],
        overrides: [Int: StreamingOverride] = [:]
    ) -> Setup {
        let tmdb = FakeTmdbService()
        tmdb.configure { $0.providers = providers }
        let backend = FakeStreamingOverrideBackend(overrides: overrides)
        return Setup(resolver: StreamingResolver(tmdb: tmdb, overrides: backend), tmdb: tmdb, backend: backend)
    }

    private func badge(_ platforms: [Int: ResolvedProvider], _ showID: Int) -> ResolvedProvider? {
        platforms[showID]
    }

    @Test func picksTheBestProviderForEachShow() async {
        let setup = makeSetup(providers: [
            1: providers(for: 1, flatrate: [TmdbFixtures.provider(8, "Netflix")]),
            2: providers(for: 2, flatrate: [TmdbFixtures.provider(9, "Max")])
        ])

        let platforms = await setup.resolver.platforms(for: [1, 2], region: "US")

        #expect(badge(platforms, 1)?.name == "Netflix")
        #expect(badge(platforms, 1)?.logoPath == "/8.jpg")
        #expect(badge(platforms, 2)?.name == "Max")
    }

    @Test func newEpisodesAreWhereTheirSeasonIsNotWhereOlderOnesWereSold() async {
        let setup = makeSetup(providers: netflix())
        setup.tmdb.configure { answers in
            answers.seasonProviders = [
                1: [4: providers(for: 1, flatrate: [TmdbFixtures.provider(531, "Paramount Plus")])],
                2: [2: providers(for: 2, flatrate: [TmdbFixtures.provider(1899, "HBO Max")])],
                3: [1: TmdbFixtures.watchProviders(showID: 3, regions: [:])]
            ]
        }

        let platforms = await setup.resolver.seasonPlatforms(for: [1: 4, 2: 3, 3: 1], region: "US")

        #expect(badge(platforms, 1)?.name == "Paramount Plus")
        #expect(badge(platforms, 2)?.name == "HBO Max", "season 3 isn't listed yet, so season 2 says where")
        #expect(badge(platforms, 3) == nil)
        #expect(await setup.resolver.seasonPlatforms(for: [:], region: "US").isEmpty)
    }

    @Test func aMembersOwnChoiceWinsForNewEpisodesToo() async {
        let setup = makeSetup(overrides: [1: DataFixtures.streamingOverride(show: 1, provider: "Criterion")])
        let platforms = await setup.resolver.seasonPlatforms(for: [1: 2], region: "US")
        #expect(badge(platforms, 1)?.name == "Criterion")
    }

    @Test func aShowWithNoProvidersHasNoBadge() async {
        let setup = makeSetup(providers: [1: TmdbFixtures.watchProviders(showID: 1, regions: [:])])

        let platforms = await setup.resolver.platforms(for: [1], region: "US")

        #expect(platforms.isEmpty)
    }

    @Test func aManualOverrideWinsForBothTheBadgeAndTheNames() async {
        let setup = makeSetup(providers: netflix(), overrides: [1: DataFixtures.streamingOverride(show: 1, provider: "Criterion")])

        let platforms = await setup.resolver.platforms(for: [1], region: "US")
        let names = await setup.resolver.lookup([1], region: "US").names

        #expect(badge(platforms, 1)?.name == "Criterion")
        #expect(names[1] == ["Criterion"])
        #expect(setup.tmdb.watchProviderCalls.isEmpty)
    }

    @Test func namesListEveryServiceWithItsLogo() async {
        let setup = makeSetup(providers: [
            1: providers(for: 1, flatrate: [TmdbFixtures.provider(8, "Netflix"), TmdbFixtures.provider(9, "Max")])
        ])

        let lookup = await setup.resolver.lookup([1], region: "US")

        #expect(lookup.names[1] == ["Netflix", "HBO Max"])
        #expect(Set(lookup.logos.keys) == ["Netflix", "HBO Max"])
        #expect(lookup.badges[1] != nil)
    }

    @Test func answersAreRememberedPerRegion() async {
        let setup = makeSetup(providers: netflix())

        _ = await setup.resolver.platforms(for: [1], region: "US")
        _ = await setup.resolver.lookup([1], region: "US").names
        #expect(setup.tmdb.watchProviderCalls == [1])
        #expect(setup.backend.fetches == 1)

        let other = await setup.resolver.platforms(for: [1], region: "GB")
        #expect(setup.tmdb.watchProviderCalls == [1, 1])
        #expect(other.isEmpty)
        #expect(badge(other, 1) == nil)
    }

    @Test func anAnswerIsWorkedOutAgainOnceItIsOld() async {
        let tmdb = FakeTmdbService()
        tmdb.configure { $0.providers = netflix() }
        let clock = TestClock()
        let resolver = StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend(overrides: [:])) { clock.now }

        _ = await resolver.platforms(for: [1], region: "US")
        clock.advance(by: 60)
        _ = await resolver.platforms(for: [1], region: "US")
        #expect(tmdb.watchProviderCalls == [1])

        clock.advance(by: 86_400)
        _ = await resolver.platforms(for: [1], region: "US")
        #expect(tmdb.watchProviderCalls == [1, 1])
    }

    @Test func invalidatingForgetsEveryRegionOfAShow() async {
        let setup = makeSetup(providers: netflix())
        _ = await setup.resolver.platforms(for: [1], region: "US")

        await setup.resolver.invalidate(showID: 1)
        _ = await setup.resolver.platforms(for: [1], region: "US")

        #expect(setup.tmdb.watchProviderCalls == [1, 1])
    }

    @Test func invalidatingOneShowKeepsTheOthers() async {
        let setup = makeSetup(providers: [
            1: providers(for: 1, flatrate: [TmdbFixtures.provider(8, "Netflix")]),
            2: providers(for: 2, flatrate: [TmdbFixtures.provider(9, "Max")])
        ])
        _ = await setup.resolver.platforms(for: [1, 2], region: "US")

        await setup.resolver.invalidate(showID: 1)
        _ = await setup.resolver.platforms(for: [1, 2], region: "US")

        #expect(setup.tmdb.watchProviderCalls.filter { $0 == 2 }.count == 1)
        #expect(setup.tmdb.watchProviderCalls.filter { $0 == 1 }.count == 2)
    }

    @Test func aFailedOverrideLookupFallsBackToTmdbWithoutKeepingTheAnswer() async {
        let setup = makeSetup(providers: netflix())
        setup.backend.failure = TestError()

        let platforms = await setup.resolver.platforms(for: [1], region: "US")
        setup.backend.failure = nil
        _ = await setup.resolver.platforms(for: [1], region: "US")

        #expect(badge(platforms, 1)?.name == "Netflix")
        #expect(setup.backend.fetches == 2)
        #expect(setup.tmdb.watchProviderCalls == [1, 1])
    }

    @Test func theMembersChoicesAreReadOnceUntilOneChanges() async {
        let setup = makeSetup(providers: netflix())
        async let shows = setup.resolver.platforms(for: [1], region: "US")
        async let seasons = setup.resolver.seasonPlatforms(for: [2: 1], region: "US")
        _ = await (shows, seasons)
        #expect(setup.backend.fetches == 1)

        setup.backend.overrides = [1: DataFixtures.streamingOverride(show: 1, provider: "Criterion")]
        await setup.resolver.invalidate(showID: 1)
        #expect(badge(await setup.resolver.platforms(for: [1], region: "US"), 1)?.name == "Criterion")
        #expect(setup.backend.fetches == 2)
    }

    @Test func nothingChosenByOneMemberIsShownToTheNext() async {
        let setup = makeSetup(providers: netflix(), overrides: [1: DataFixtures.streamingOverride(show: 1, provider: "Criterion")])
        let resolver = setup.resolver
        // The first member signs out while their choices are still on the way.
        setup.backend.onFetch = { await resolver.forgetEverything() }
        _ = await resolver.platforms(for: [1], region: "US")
        setup.backend.onFetch = nil
        setup.backend.overrides = [:]

        #expect(badge(await resolver.platforms(for: [1], region: "US"), 1)?.name == "Netflix")
    }

    @Test func aShowWithoutAnAnswerIsLeftOutOfTheNames() async {
        let setup = makeSetup()

        let names = await setup.resolver.lookup([1], region: "US").names

        #expect(names[1] == nil)
    }

    @Test func aShowTmdbCannotAnswerForGetsNoBadgeAndIsRetriedLater() async {
        let setup = makeSetup()

        let first = await setup.resolver.platforms(for: [1], region: "US")
        _ = await setup.resolver.platforms(for: [1], region: "US")

        #expect(badge(first, 1) == nil)
        #expect(setup.tmdb.watchProviderCalls == [1, 1])
    }

    @Test func noShowsMeansNoWork() async {
        let setup = makeSetup()
        #expect(await setup.resolver.platforms(for: [], region: "US").isEmpty)
        #expect(setup.backend.fetches == 0)
    }

    @Test func duplicateIDsAreAnsweredOnce() async {
        let setup = makeSetup(providers: netflix())
        let platforms = await setup.resolver.platforms(for: [1, 1], region: "US")

        #expect(platforms.count == 1)
        #expect(setup.tmdb.watchProviderCalls == [1])
    }

    @Test func anAnswerThatArrivesAfterAnInvalidationIsNotRemembered() async {
        let setup = makeSetup(providers: netflix())
        let resolver = setup.resolver
        setup.backend.onFetch = { await resolver.invalidate(showID: 1) }

        _ = await resolver.platforms(for: [1], region: "US")
        setup.backend.onFetch = nil
        let later = await resolver.platforms(for: [1], region: "US")

        #expect(setup.tmdb.watchProviderCalls == [1, 1])
        #expect(badge(later, 1)?.name == "Netflix")
    }
}
