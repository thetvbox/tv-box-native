import Foundation
import Testing
import TVBoxSearch

@MainActor
struct RecentSearchesTests {
    private let defaults: UserDefaults = {
        let name = "recent-searches-\(UUID().uuidString)"
        return UserDefaults(suiteName: name) ?? .standard
    }()

    private let userID = UUID()

    @Test func theNewestSearchComesFirstOnceAndIsKept() {
        let recents = RecentSearches(defaults: defaults, userID: userID)

        recents.remember("bear")
        recents.remember("  Severance ")
        recents.remember("BEAR")
        recents.remember("   ")

        #expect(recents.queries == ["BEAR", "Severance"])
        #expect(RecentSearches(defaults: defaults, userID: userID).queries == ["BEAR", "Severance"])
        #expect(RecentSearches(defaults: defaults, userID: UUID()).queries.isEmpty)
    }

    @Test func onlyTheLatestFewAreKept() {
        let recents = RecentSearches(defaults: defaults, userID: userID)
        for number in 1...10 { recents.remember("show \(number)") }

        #expect(recents.queries.count == 8)
        #expect(recents.queries.first == "show 10")
    }

    @Test func clearingForgetsThem() {
        let recents = RecentSearches(defaults: defaults, userID: userID)
        recents.remember("bear")

        recents.clear()

        #expect(recents.queries.isEmpty)
        #expect(RecentSearches(defaults: defaults, userID: userID).queries.isEmpty)
    }
}
