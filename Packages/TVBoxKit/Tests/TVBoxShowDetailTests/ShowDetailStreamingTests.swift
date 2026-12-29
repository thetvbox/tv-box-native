import Foundation
import Testing
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailStreamingTests {
    @Test func theWatchLinkIsTheOneForTheServiceTheShowStreamsOn() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        #expect(model.watchLink == nil)

        await model.loadWatchLinks()

        #expect(model.watchLinks.count == 2)
        #expect(model.watchLink?.service == "apple")
        #expect(model.watchLink?.playURL.absoluteString == "https://tv.apple.com/episode/1")
        #expect(harness.guide.linkReads == [ShowDetailHarness.showID])
    }

    @Test func theServiceIsTheOneWithTheSeasonInProgressAndFollowsTheMemberToTheNext() async {
        func on(_ id: Int, _ name: String) -> TmdbWatchProviders {
            TmdbFixtures.watchProviders(
                showID: ShowDetailHarness.showID, regions: [ShowDetailHarness.region: ["flatrate": [TmdbFixtures.provider(id, name)]]]
            )
        }
        let harness = ShowDetailHarness()
        harness.tmdb.configure { $0.seasonProviders[ShowDetailHarness.showID] = [1: on(8, "Netflix"), 2: on(531, "Paramount Plus")] }
        for episode in 1...2 { harness.watch(season: 1, episode: episode) }
        let model = await harness.loadedModel()
        #expect(model.provider?.name == "Netflix")

        harness.watch(season: 1, episode: 3)
        await harness.library.watched.load(showID: ShowDetailHarness.showID)
        await model.readSeasonInProgress()
        #expect(model.provider?.name == "Paramount Plus")
    }

    @Test func watchLinksThatFailToLoadLeaveThePageWithoutOne() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.guide.fail(with: .unreadableResponse)

        await model.loadWatchLinks()

        #expect(model.watchLink == nil)
        #expect(model.errorMessage == nil)
    }

    @Test func whereToWatchWaitsForTheServiceThenKeepsTheSameNameAsItsLinkArrives() async throws {
        let harness = ShowDetailHarness()
        #expect(harness.model().watchOffer == .loading)

        let model = await harness.loadedModel()
        #expect(model.watchOffer.isFindingLink)
        #expect(model.watchOffer.link == nil)
        guard case let .service(name, _, _) = model.watchOffer else {
            Issue.record("Expected the service")
            return
        }
        #expect(name == "Apple TV")

        await model.loadWatchLinks()
        guard case let .service(sameName, _, .ready(link)) = model.watchOffer else {
            Issue.record("Expected the link")
            return
        }
        #expect(sameName == name)
        #expect(model.watchOffer.link == link)
        #expect(!model.watchOffer.isFindingLink)
    }

    @Test func aServiceWithoutALinkSaysSoOnlyOnceTheLinksAreIn() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.guide.fail(with: .unreadableResponse)

        await model.loadWatchLinks()

        guard case .service(_, _, .missing) = model.watchOffer else {
            Issue.record("Expected no link")
            return
        }
        #expect(!model.watchOffer.isFindingLink)
    }

    @Test func aShowWithNoServiceIsNowhereUnlessALinkSaysOtherwise() async {
        let harness = ShowDetailHarness()
        harness.tmdb.configure { $0.providers = [:] }
        let model = await harness.loadedModel()
        #expect(model.watchOffer == .loading)

        await model.loadWatchLinks()
        #expect(model.watchOffer.link?.service == "prime")

        let lost = ShowDetailHarness()
        lost.tmdb.configure { $0.providers = [:] }
        lost.guide.fail(with: .unreadableResponse)
        let alone = await lost.loadedModel()
        await alone.loadWatchLinks()
        #expect(alone.watchOffer == .nowhere)
        #expect(alone.watchOffer.link == nil)
        #expect(!alone.watchOffer.isFindingLink)
    }

    @Test func providerChoicesComeMostPopularFirstAndLoadOnce() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()

        await model.loadProviderChoices()
        harness.tmdb.configure { $0.providerList = [] }
        await model.loadProviderChoices()

        #expect(model.providerChoices?.map(\.name) == ["Apple TV+", "Netflix"])
        #expect(model.popularChoices.map(\.name) == ["Netflix", "Apple TV+"])
    }

    @Test func providerChoicesCancelledOnTheWayBackSayNothing() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.tmdb.configure { $0.thrown = CancellationError() }

        await model.loadProviderChoices()

        #expect(model.providerChoices == nil)
        #expect(model.providerChoicesError == nil)
    }

    @Test func providerChoicesThatFailToLoadSayWhy() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.tmdb.configure { $0.failure = .notFound }

        await model.loadProviderChoices()

        #expect(model.providerChoices == nil)
        #expect(model.providerChoicesError != nil)
        #expect(model.errorMessage == nil)

        harness.tmdb.configure { $0.failure = nil }
        await model.loadProviderChoices()

        #expect(model.providerChoices?.isEmpty == false)
        #expect(model.providerChoicesError == nil)
    }

    @Test func choosingAProviderOverridesTheBadgeAndClearingRestoresIt() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        let netflix = ProviderChoice(id: 8, name: "Netflix", logoPath: "/netflix.png")

        await model.chooseProvider(netflix)
        #expect(model.streamingOverride?.providerName == "Netflix")
        #expect(model.provider?.name == "Netflix")

        await model.clearProvider()
        #expect(model.streamingOverride == nil)
        #expect(model.provider?.name == "Apple TV+")
    }

    @Test func aProviderChangeThatFailsSaysWhy() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.overrides.failure = TestError()

        await model.chooseProvider(ProviderChoice(id: 8, name: "Netflix", logoPath: nil))
        #expect(model.errorMessage != nil)
        #expect(model.provider?.name == "Apple TV+")

        model.dismissError()
        await model.clearProvider()
        #expect(model.errorMessage != nil)
    }
}
