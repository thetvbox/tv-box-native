import XCTest

final class ActivityFilterUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openFeed() -> XCUIApplication {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.friends])
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
        return app
    }

    /// Picks one of a filter button's choices from its menu.
    @MainActor
    private func pick(_ choice: String, in app: XCUIApplication) {
        app.buttons.matching(identifier: AccessibilityID.Activity.filters).allElementsBoundByIndex.first(where: \.isHittable)?.tap()
        app.buttons[choice].tapWhenReady()
    }

    @MainActor
    func testAFaceShowsOnePersonsActivityAndEveryoneBringsTheRestBack() {
        let app = openFeed()
        let grace = app.element(containing: "Grace Hopper rated Slow Horses")
        let ada = app.buttons[AccessibilityID.Choice.person("Ada Lovelace")]
        ada.tapWhenReady()

        XCTAssertTrue(ada.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").exists)
        for _ in 0..<UITimeout.shortFeedSwipes where !grace.exists {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertFalse(grace.exists, "only Ada's rows are left, all the way down")

        let everyone = app.buttons[AccessibilityID.Choice.everyone]
        app.scroll(to: everyone, up: false)
        everyone.tap()
        XCTAssertTrue(everyone.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        app.scroll(toExisting: grace)
    }

    @MainActor
    func testTheMenuShowsOneKindOfActivityAndItsChipTakesItOff() {
        let app = openFeed()
        let finished = app.element(containing: "Ada Lovelace finished Andor")
        pick("New Follows", in: app)

        XCTAssertTrue(finished.disappears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Grace Hopper followed Ada").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.Activity.seeAllWatching].exists)
        let chip = app.buttons[AccessibilityID.Activity.appliedFilter]
        XCTAssertEqual(chip.label, "Remove New Follows")
        chip.tap()
        XCTAssertTrue(finished.appears(timeout: UITimeout.element))
        XCTAssertFalse(chip.exists)
    }

    @MainActor
    func testWatchingNowNarrowsToAGenreAndToAFace() {
        let app = openFeed()
        app.buttons[AccessibilityID.Activity.seeAllWatching].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Watching Now"].appears(timeout: UITimeout.element))
        let grace = app.element(containing: "@grace · 5 of 8")
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))
        app.waitForStillness()

        pick("War & Politics", in: app)
        XCTAssertTrue(grace.disappears(timeout: UITimeout.element), "The Bear isn't a war story")
        XCTAssertTrue(app.element(containing: "@ada").exists)
        pick("Clear Filters", in: app)
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))

        app.buttons[AccessibilityID.Choice.person("Grace Hopper")].tap()
        XCTAssertTrue(app.element(containing: "@ada").disappears(timeout: UITimeout.element))
        XCTAssertTrue(grace.exists)
    }

    @MainActor
    func testALongPressComparesWithSomeoneAndUnfollowsThemWithAnUndo() {
        let app = openFeed()
        let row = app.element(containing: "Ada Lovelace finished Andor")

        row.press(forDuration: UITimeout.longPress)
        app.buttons["Compare with @ada"].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.Compare.match).appears(timeout: UITimeout.element))
        app.goBack()

        row.press(forDuration: UITimeout.longPress)
        app.buttons["Unfollow @ada"].tapWhenReady()
        XCTAssertTrue(row.disappears(timeout: UITimeout.element), "only people followed are in the feed")
        app.buttons[AccessibilityID.Undo.button].tapWhenReady()
        XCTAssertTrue(row.appears(timeout: UITimeout.element))
    }
}
