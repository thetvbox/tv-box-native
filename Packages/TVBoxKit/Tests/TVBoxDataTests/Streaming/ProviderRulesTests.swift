import Testing
@testable import TVBoxData
import TVBoxTestSupport

struct ProviderRulesTests {
    private func region(
        flatrate: [[String: Any]]? = nil,
        free: [[String: Any]]? = nil,
        ads: [[String: Any]]? = nil
    ) -> TmdbWatchProviderRegion {
        TmdbFixtures.region(flatrate: flatrate, free: free, ads: ads)
    }

    private func providers(_ rows: [[String: Any]]) -> [TmdbWatchProvider] {
        TmdbFixtures.decode([TmdbWatchProvider].self, rows)
    }

    @Test func dedupingKeepsTheFirstOfEachProviderInPriorityOrder() {
        let list = providers([
            TmdbFixtures.provider(2, "Hulu", priority: 5),
            TmdbFixtures.provider(1, "Netflix", priority: 1),
            TmdbFixtures.provider(2, "Hulu", priority: 9)
        ])
        #expect(ProviderRules.deduped(list).map(\.providerName) == ["Netflix", "Hulu"])
    }

    @Test(arguments: [
        "Max Amazon Channel", "Starz Apple TV Channel", "AMC+ Roku Premium Channel", "Showtime Prime Video Channel",
        "Epix Google Play Channel",
        "YouTube TV", "YouTubeTV", "fuboTV", "Sling TV", "Philo", "DirecTV Stream", "Hulu + Live TV", "Vidgo", "Frndly TV",
        "TBS", "tnt", "FX", "A&E", "CBS", "The CW", "National Geographic"
    ])
    func lowSignalProvidersAreRecognised(name: String) {
        #expect(ProviderRules.isLowSignal(name))
    }

    @Test(arguments: [
        "Netflix", "Hulu", "Max", "Disney Plus", "Paramount Plus", "CBS All Access", "Peacock Premium", "Apple TV Plus",
        "Amazon Prime Video"
    ])
    func directProvidersAreNotLowSignal(name: String) {
        #expect(!ProviderRules.isLowSignal(name))
    }

    @Test func surroundingSpacesDoNotHideALowSignalName() {
        #expect(ProviderRules.isLowSignal("  CBS  "))
    }

    @Test func noRegionHasNoBestProvider() {
        #expect(ProviderRules.bestFree(in: nil) == nil)
    }

    @Test func subscriptionBeatsFreeAndSkipsLowSignalProviders() {
        let region = region(
            flatrate: [TmdbFixtures.provider(1, "Max Amazon Channel", priority: 1), TmdbFixtures.provider(2, "Max", priority: 2)],
            free: [TmdbFixtures.provider(3, "Tubi", priority: 1)]
        )
        #expect(ProviderRules.bestFree(in: region)?.providerName == "Max")
    }

    @Test func whenEverySubscriptionIsLowSignalTheTopOneIsUsed() {
        let region = region(
            flatrate: [TmdbFixtures.provider(1, "Max Amazon Channel", priority: 1)],
            free: [TmdbFixtures.provider(3, "Tubi", priority: 1)]
        )
        #expect(ProviderRules.bestFree(in: region)?.providerName == "Max Amazon Channel")
    }

    @Test func freeAndAdSupportedAreUsedWithoutASubscription() {
        let region = region(free: [TmdbFixtures.provider(3, "Tubi", priority: 2)], ads: [TmdbFixtures.provider(4, "Pluto TV", priority: 1)])
        #expect(ProviderRules.bestFree(in: region)?.providerName == "Pluto TV")
    }

    @Test func aRegionWithNothingHasNoBestProvider() {
        #expect(ProviderRules.bestFree(in: region()) == nil)
    }

    @Test func servicesCoverEveryDirectProviderAndCountPlansAsOne() {
        let region = region(
            flatrate: [
                TmdbFixtures.provider(1, "Netflix"), TmdbFixtures.provider(2, "Max Amazon Channel"),
                TmdbFixtures.provider(5, "Netflix Standard with Ads", priority: 2)
            ],
            free: [TmdbFixtures.provider(3, "Tubi")],
            ads: [TmdbFixtures.provider(3, "Tubi"), TmdbFixtures.provider(4, "CBS")]
        )
        let services = ProviderRules.services(in: region)
        #expect(Set(services.map(\.name)) == ["Netflix", "Tubi"])
        #expect(services.first { $0.name == "Netflix" }?.logoPath == "/1.jpg")
    }

    @Test func noRegionHasNoServices() {
        #expect(ProviderRules.services(in: nil).isEmpty)
        #expect(ProviderRules.services(in: region()).isEmpty)
    }
}
