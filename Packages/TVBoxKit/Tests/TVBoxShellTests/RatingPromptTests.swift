import Foundation
import Testing
@testable import TVBoxShell
import TVBoxTestSupport

@MainActor
struct RatingPromptTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let suite = TestDefaults()
    private var defaults: UserDefaults { suite.values }

    private func prompt(version: String = "1.2", day: Double) -> RatingPrompt {
        RatingPrompt(version: version, defaults: defaults) { Self.start.addingTimeInterval(day * 86_400) }
    }

    private func markEpisodes(_ count: Int, in prompt: RatingPrompt) {
        for _ in 0 ..< count { prompt.markedEpisode() }
    }

    @Test func aNewMemberIsntAskedHoweverMuchTheyFinish() {
        let first = prompt(day: 0)
        first.finishedShow()
        #expect(!first.isDue)

        let settledIn = prompt(day: 4)
        #expect(!settledIn.isDue, "Opening the app is never what asks")
        settledIn.markedEpisode()
        #expect(settledIn.isDue)
    }

    @Test func aFinishedShowEarnsItAndSoDoTenEpisodes() {
        _ = prompt(day: 0)
        let finishing = prompt(day: 10)
        finishing.finishedShow()
        #expect(finishing.isDue)
        finishing.asked()

        let marking = prompt(version: "1.3", day: 200)
        markEpisodes(9, in: marking)
        #expect(!marking.isDue)
        marking.markedEpisode()
        #expect(marking.isDue)
    }

    @Test func askingAgainTakesANewReleaseMonthsAndMoreWatching() {
        _ = prompt(day: 0)
        let asking = prompt(day: 10)
        asking.finishedShow()
        asking.asked()
        #expect(!asking.isDue)

        let sameRelease = prompt(day: 200)
        sameRelease.finishedShow()
        #expect(!sameRelease.isDue)
        let tooSoon = prompt(version: "1.3", day: 60)
        tooSoon.finishedShow()
        #expect(!tooSoon.isDue)
        let nextRelease = prompt(version: "1.3", day: 200)
        nextRelease.finishedShow()
        #expect(nextRelease.isDue)
    }
}
