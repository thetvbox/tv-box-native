import Foundation
import Testing
@testable import TVBoxShell

@MainActor
struct RatingPromptTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let defaults: UserDefaults

    init() {
        let suite = "rating-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
    }

    private func prompt(version: String = "1.2", day: Double) -> RatingPrompt {
        RatingPrompt(version: version, defaults: defaults) { Self.start.addingTimeInterval(day * 86_400) }
    }

    private func finishShows(_ count: Int = ShellConstants.Rating.finishedShows, in prompt: RatingPrompt) {
        for _ in 0 ..< count { prompt.finishedShow() }
    }

    @Test func aNewMemberIsntAskedHoweverMuchTheyFinish() {
        let first = prompt(day: 0)
        finishShows(in: first)
        #expect(!first.isDue)

        let weekOn = prompt(day: 8)
        #expect(!weekOn.isDue, "Opening the app is never what asks")
        weekOn.finishedShow()
        #expect(weekOn.isDue)
    }

    @Test func aFewFinishedShowsAreNeeded() {
        _ = prompt(day: 0)
        let later = prompt(day: 10)
        finishShows(2, in: later)
        #expect(!later.isDue)
        later.finishedShow()
        #expect(later.isDue)
    }

    @Test func askingAgainTakesANewReleaseMonthsAndMoreFinishedShows() {
        _ = prompt(day: 0)
        let asking = prompt(day: 10)
        finishShows(in: asking)
        asking.asked()
        #expect(!asking.isDue)

        let sameRelease = prompt(day: 200)
        finishShows(in: sameRelease)
        #expect(!sameRelease.isDue)
        let tooSoon = prompt(version: "1.3", day: 60)
        tooSoon.finishedShow()
        #expect(!tooSoon.isDue)
        let nextRelease = prompt(version: "1.3", day: 200)
        nextRelease.finishedShow()
        #expect(nextRelease.isDue)
    }
}
