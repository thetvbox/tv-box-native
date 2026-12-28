import Foundation
import Testing
import TVBoxProfile

struct WatchTimeDeckTests {
    private let member = UUID()
    private let day = Date(timeIntervalSince1970: 1_798_459_200)
    private let activities = [
        WatchTimeActivity(name: "naps", minutes: 20), WatchTimeActivity(name: "lessons", minutes: 30),
        WatchTimeActivity(name: "matches", minutes: 90), WatchTimeActivity(name: "films", minutes: 120),
        WatchTimeActivity(name: "marathons", minutes: 270), WatchTimeActivity(name: "nights", minutes: 480),
        WatchTimeActivity(name: "flights", minutes: 840), WatchTimeActivity(name: "climbs", minutes: 10_080)
    ]

    private func deck(minutes: Int = 7_920, picks: [String] = [], member: UUID? = nil, day: Date? = nil) -> WatchTimeDeck {
        WatchTimeDeck(minutes: minutes, activities: activities, picks: picks, member: member ?? self.member, day: day ?? self.day)
    }

    @Test func countsWhatTheHoursFillAndLeavesOutWhatIsTooLongOrTooManyToPicture() {
        let names = deck().comparisons.map(\.name)

        #expect(deck().comparisons.contains(WatchTimeComparison(name: "flights", count: 9)))
        #expect(!names.contains("climbs"), "132 hours don't fill a week's climb")
        #expect(!names.contains("naps"), "396 naps are too many to picture")
        #expect(deck(minutes: 100).comparisons.map(\.name).sorted() == ["lessons", "matches", "naps"])
        #expect(deck(minutes: 10).comparisons.isEmpty)
    }

    @Test func theOrderHoldsAllDayAndDiffersByMemberAndByDay() {
        let orders = (0..<10).map { _ in deck(member: UUID()).comparisons }
        let days = (0..<10).map { deck(day: day.addingTimeInterval(Double($0) * 86_400)).comparisons }

        #expect(deck() == deck(day: day.addingTimeInterval(60)))
        #expect(Set(orders.map { $0.map(\.name) }).count > 1)
        #expect(Set(days.map { $0.map(\.name) }).count > 1)
    }

    @Test func whatSuitsTheShowsComesFirst() {
        let names = deck(picks: ["marathons", "matches", "something unknown"]).comparisons.map(\.name)

        #expect(Set(names.prefix(2)) == ["marathons", "matches"])
        #expect(names.count == deck().comparisons.count)
    }

    @Test func tapsGoThroughEveryComparisonBeforeRepeatingOne() {
        let deck = deck()
        var seen = [deck.comparisons[0].name]
        for _ in deck.comparisons.dropFirst() { seen = deck.advanced(from: seen) }
        #expect(Set(seen).count == deck.comparisons.count)

        let again = deck.advanced(from: seen)

        #expect(again.count == 1)
        #expect(again != [seen[seen.count - 1]])
    }

    @Test func aMatchFoundLateWaitsForTheNextTap() throws {
        let first = try #require(deck().comparisons.first)
        let late = try #require(deck().comparisons.last)
        let matched = deck(picks: [late.name])

        #expect(matched.shown(seen: [first.name]) == first)
        #expect(matched.shown(seen: matched.advanced(from: [first.name])) == late)
    }

    @Test func aComparisonThatNoLongerFitsGivesWayToOneThatDoes() {
        let short = deck(minutes: 25)

        #expect(short.shown(seen: ["flights"])?.name == "naps")
        #expect(short.advanced(from: ["naps"]) == ["naps"], "with only one there's nothing to go on to")
        #expect(deck(minutes: 0).shown(seen: []) == nil)
    }
}
