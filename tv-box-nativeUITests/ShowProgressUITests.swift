import XCTest

/// A show's progress: the season cards, the next episode's card, and an episode's own page.
final class ShowProgressUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Opens The Bear from its Home tile, which scrolls its page to the next episode.
    @MainActor
    private func openTheBear() -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHomeTile(ShowID.bear)
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        let nextEpisode = app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 4)]
        XCTAssertTrue(nextEpisode.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testASeasonCardOpensThatSeasonsEpisodes() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        let firstSeason = app.buttons[AccessibilityID.ShowDetail.seasonProgress(1)]
        app.scroll(to: firstSeason)

        firstSeason.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 1)].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheNextEpisodeCardMarksItNowOrOnADayPicked() {
        let app = openTheBear()
        let card = app.buttons[AccessibilityID.ShowDetail.nextUp]
        // The check has a context menu, so it reads as a pop-up button and is found by its identifier alone.
        let mark = app.descendants(matching: .any).matching(identifier: AccessibilityID.ShowDetail.markNextUp).firstMatch
        app.scroll(to: card, up: false, limit: UITimeout.longPageSwipes)

        mark.tap()
        XCTAssertTrue(card.waitForLabel(containing: "Episode 5"))

        mark.press(forDuration: UITimeout.longPress)
        app.buttons["On a Date…"].tapWhenReady()
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()
        XCTAssertTrue(card.waitForLabel(containing: "Episode 6"))
    }

    @MainActor
    func testAnEpisodesPageMarksItOnAnUnknownDayOrADayPickedAndSaysWhenItHasNoSynopsis() {
        let app = openTheBear()
        let details = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 1, number: 8)]
        app.scroll(to: details)
        details.tap()
        XCTAssertTrue(app.element(containing: "No synopsis yet.").appears(timeout: UITimeout.navigation))

        // The day menu reads as a pop-up button, so it's found by its title alone.
        app.descendants(matching: .any).matching(identifier: "Other Day").firstMatch.tapWhenReady()
        app.buttons["Date Unknown"].tapWhenReady()
        let changeDate = app.descendants(matching: .any).matching(identifier: "Change Date").firstMatch
        XCTAssertTrue(changeDate.appears(timeout: UITimeout.element))

        changeDate.tap()
        app.buttons["On a Date…"].tapWhenReady()
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Watched").appears(timeout: UITimeout.element))
    }
}
