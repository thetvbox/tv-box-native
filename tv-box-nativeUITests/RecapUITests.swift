import XCTest

final class RecapUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheReviewPagesThroughTheYearToItsCardAndStartsOver() {
        let app = UILaunch.recap()
        app.swipeUp()
        XCTAssertTrue(app.recapPage("watching").appears(timeout: UITimeout.element))
        let finished = app.recapPage("finished")
        for _ in 0..<UITimeout.swipes where !finished.exists {
            app.swipeUp()
        }
        XCTAssertTrue(app.element(containing: "more.").appears(timeout: UITimeout.element))
        let sharing = app.recapPage("sharing")
        for _ in 0..<UITimeout.swipes where !sharing.exists {
            app.swipeUp()
        }
        XCTAssertTrue(app.buttons[AccessibilityID.Recap.shareYear].appears(timeout: UITimeout.element))

        app.buttons[AccessibilityID.Recap.startOver].tap()
        XCTAssertTrue(app.recapPage("opening").appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Recap.close].tap()

        XCTAssertTrue(app.buttons[AccessibilityID.Recap.open].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testASingleYearOpensWithItsTitleAndNoYearsToPick() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: RecapSeed.december)
        app.buttons[AccessibilityID.Recap.open].tap()

        XCTAssertTrue(app.recapPage("opening").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.navigationBars.buttons[RecapSeed.latestYear].exists)
    }

    @MainActor
    func testAnEarlierYearIsPickedFromTheTitleAndShowsItsRewatch() {
        let app = UILaunch.recap()
        let year = RecapSeed.rewatchYear

        app.navigationBars.buttons[RecapSeed.latestYear].tap()
        app.buttons[year].tapWhenReady()
        XCTAssertTrue(app.staticTexts[year].appears(timeout: UITimeout.element))
        app.swipeUp()

        XCTAssertTrue(app.recapPage("rewatches").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testOutOfItsSeasonTheReviewWaitsInWatchTimeAndSettings() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: RecapSeed.june)
        XCTAssertFalse(app.buttons[AccessibilityID.Recap.open].exists)
        let row = app.buttons[AccessibilityID.Profile.watchTimeReview]
        app.scroll(to: row)
        row.tap()
        XCTAssertTrue(app.navigationBars[RecapSeed.latestYear].appears(timeout: UITimeout.navigation))
        app.buttons[AccessibilityID.Recap.close].tap()
        XCTAssertTrue(app.recapPage("opening").disappears(timeout: UITimeout.navigation))

        app.openSettings()
        app.waitForStillness()
        let setting = app.buttons[AccessibilityID.Settings.yearInReview]
        app.scroll(to: setting)
        setting.tap()
        XCTAssertTrue(app.navigationBars[RecapSeed.latestYear].appears(timeout: UITimeout.navigation))
        app.buttons[AccessibilityID.Recap.close].tap()
        XCTAssertTrue(app.navigationBars["Settings"].appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testInJanuaryTheCardStaysOnTheYearThatJustEnded() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: RecapSeed.januaryAfter)

        let card = app.buttons[AccessibilityID.Recap.open]
        XCTAssertTrue(card.appears(timeout: UITimeout.element))
        XCTAssertTrue(card.label.contains(RecapSeed.latestYear))
    }

    @MainActor
    func testTheYearsCardIsSharedFromTheToolbar() {
        let app = UILaunch.recap()

        app.buttons[AccessibilityID.Recap.share].tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)["Copy"].appears(timeout: UITimeout.element))
    }
}
