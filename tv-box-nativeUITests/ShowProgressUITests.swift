import XCTest

/// A show's progress: its seasons, the next episode's card, and an episode's own page.
final class ShowProgressUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Opens The Bear from its Home tile, on the card of its next episode.
    @MainActor
    private func openTheBear() -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHomeTile(ShowID.bear)
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        let next = app.buttons[AccessibilityID.ShowDetail.nextUp]
        XCTAssertTrue(next.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        XCTAssertTrue(next.waitForLabel(containing: "Up Next, Season 1, Episode 4"))
        return app
    }

    @MainActor
    func testTheNextEpisodeCardMarksItNowOrOnADayPickedUntilCaughtUp() {
        let app = openTheBear()
        let card = app.buttons[AccessibilityID.ShowDetail.nextUp]
        // The check has a context menu, so it reads as a pop-up button and is found by its identifier alone.
        let mark = app.anyElement(AccessibilityID.ShowDetail.markNextUp)

        mark.tap()
        XCTAssertTrue(card.waitForLabel(containing: "Episode 5"))

        mark.press(forDuration: UITimeout.longPress)
        app.buttons["On a Date…"].tapWhenReady()
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()
        XCTAssertTrue(card.waitForLabel(containing: "Episode 6"))

        app.chooseFromOverflowMenu("Mark All Watched")
        app.buttons["Today"].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDetail.standing).waitForLabel(containing: "You're All Caught Up"))
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.logRewatch].exists)
    }

    @MainActor
    func testAnEpisodesPageMarksItOnAnUnknownDayOrADayPickedAndSaysWhenItHasNoSynopsis() {
        let app = openTheBear()
        app.buttons[AccessibilityID.ShowDetail.nextUp].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDetail.episodeSheet).appears(timeout: UITimeout.navigation))
        app.buttons["Close"].tapWhenReady()

        let details = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 1, number: 8)]
        app.scroll(to: details)
        details.tap()
        XCTAssertTrue(app.element(containing: "No synopsis yet.").appears(timeout: UITimeout.navigation))

        // The day menu reads as a pop-up button, so it's found by its title alone.
        app.anyElement("Other Day").tapWhenReady()
        app.buttons["Date Unknown"].tapWhenReady()
        let changeDate = app.anyElement("Change Date")
        XCTAssertTrue(changeDate.appears(timeout: UITimeout.element))

        changeDate.tap()
        app.buttons["On a Date…"].tapWhenReady()
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Watched").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAShowWithNothingToWatchSaysWhy() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.airing])
        app.waitForHome()

        let standings = [(ShowID.saltMarsh, "Coming Up, Season 1, Episode 2"), (ShowID.longWinter, "No Episodes Yet")]
        for (show, standing) in standings {
            let tile = app.buttons[AccessibilityID.Home.card(show)]
            app.scroll(clearOfTabBar: tile)
            tile.tap()
            XCTAssertTrue(app.showLead.waitForLabel(containing: standing))
            app.goBack()
        }
    }

    @MainActor
    func testASeasonIsMarkedOnADayPicked() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        let season = app.anyElement(AccessibilityID.ShowDetail.seasonMenu)
        app.scroll(toMenu: season)

        season.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: UITimeout.longPress)
        app.buttons["On a Date…"].tapWhenReady()
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()

        let progress = app.staticTexts[AccessibilityID.ShowDetail.progress]
        XCTAssertTrue(progress.waits(for: \.label, toBe: "9 of 19 watched", timeout: UITimeout.element))
        XCTAssertTrue(app.showLead.waitForLabel(containing: "Season 2, Episode 1"), "the next season's first episode leads the page")

        let question = app.staticTexts["How was Season 1?"]
        app.scroll(to: question, up: false)
        app.anyElement(AccessibilityID.ShowDetail.ratingAsk).coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.5)).tap()
        XCTAssertTrue(question.disappears(timeout: UITimeout.element))
    }
}
