import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct ServiceNameTests {
    @Test func renamedServicesShowTheirCurrentNames() {
        #expect(ServiceName.display("Apple TV+") == "Apple TV")
        #expect(ServiceName.display("Max") == "HBO Max")
        #expect(ServiceName.display("Netflix") == "Netflix")
    }

    @Test func aServicesPlansGoByItsName() {
        #expect(ServiceName.short("Peacock Premium Plus") == "Peacock")
        #expect(ServiceName.short("Paramount Plus Essential") == "Paramount+")
        #expect(ServiceName.short("Apple TV+") == "Apple TV")
    }

    @Test func servicesAreOrderedByHowKnownTheyAreThenByName() {
        #expect(ServiceName.ordered(["Tubi", "Hulu", "Acorn TV", "Netflix", "Hulu"]) == ["Netflix", "Hulu", "Acorn TV", "Tubi"])
    }

    @Test func wellKnownServicesLeadAndShopsAndRepeatsAreLeftOut() {
        let listed = [
            "Netflix", "Screambox", "Amazon Prime Video", "Apple TV", "JustWatch TV Free", "Amazon Video", "Hulu", "AMC+ Amazon Channel",
            "Peacock Premium", "Peacock Premium Plus", "Crunchyroll"
        ]
        let services = listed.enumerated().map { index, name in
            TmdbFixtures.decode(TmdbProviderListItem.self, [
                "provider_id": index, "provider_name": name, "logo_path": NSNull(), "display_priority": index,
                "display_priorities": [String: Int]()
            ])
        }
        let leading = ServiceName.leading(services, limit: 7)
        #expect(leading.map(\.providerName) == [
            "Netflix", "Amazon Prime Video", "Hulu", "Apple TV", "Peacock Premium", "Screambox", "Crunchyroll"
        ])
        #expect(ServiceName.leading(services, limit: 2).count == 2)
    }
}
