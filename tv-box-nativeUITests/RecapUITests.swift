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
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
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
    func testTheYearsCardIsSharedFromTheToolbar() {
        let app = UILaunch.recap()

        app.buttons[AccessibilityID.Recap.share].tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)["Copy"].appears(timeout: UITimeout.element))
    }
}
