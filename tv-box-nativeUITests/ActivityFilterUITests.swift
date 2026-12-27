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

    @MainActor
    func testPickingSomeoneNarrowsTheFeedShowsThemAsAChipAndTheChipTakesThemOff() {
        let app = openFeed()
        let grace = app.element(containing: "Grace Hopper rated Slow Horses")
        let filters = app.navigationBars.buttons[AccessibilityID.Activity.filters]
        filters.tapWhenReady()
        pick("Ada Lovelace", in: app)

        let chips = app.anyElement(AccessibilityID.Activity.appliedFilters)
        XCTAssertTrue(chips.appears(timeout: UITimeout.element), "The filters on show over the feed")
        XCTAssertEqual(filters.label, "Filters On")
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").exists)
        for _ in 0..<UITimeout.shortFeedSwipes where !grace.exists {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertFalse(grace.exists, "only Ada's rows are left, all the way down")

        app.scroll(to: chips, up: false)
        app.buttons["Remove Ada Lovelace"].tapWhenReady()
        XCTAssertTrue(chips.disappears(timeout: UITimeout.element))
        app.scroll(toExisting: grace)
    }

    @MainActor
    func testFiltersNarrowWhatFriendsAreWatchingAndClearAllShowsEveryShowAgain() {
        let app = openFeed()
        app.buttons[AccessibilityID.Activity.seeAllWatching].tap()
        let bar = app.navigationBars["Watching Now"]
        XCTAssertTrue(bar.appears(timeout: UITimeout.element))
        let grace = app.element(containing: "@grace · 5 of 8")
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))

        let filters = bar.buttons[AccessibilityID.Activity.filters]
        filters.tapWhenReady()
        pick("War & Politics", in: app)
        XCTAssertTrue(grace.disappears(timeout: UITimeout.element), "The Bear isn't a war story")
        XCTAssertTrue(app.element(containing: "@ada").exists)

        app.buttons[AccessibilityID.Activity.clearChips].tapWhenReady()
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))

        filters.tapWhenReady()
        pick("War & Politics", in: app)
        XCTAssertTrue(grace.disappears(timeout: UITimeout.element))
        filters.tapWhenReady()
        app.navigationBars["Filter"].buttons[AccessibilityID.Activity.clearFilters].tapWhenReady()
        closeSheet(in: app)
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))
    }

    /// Turns a person or genre on in the filter sheet, then closes it.
    @MainActor
    private func pick(_ name: String, in app: XCUIApplication) {
        let choices = [AccessibilityID.Choice.person(name), AccessibilityID.Choice.chip(name)]
        app.buttons.matching(NSPredicate(format: "identifier IN %@", choices)).firstMatch.tapWhenReady()
        closeSheet(in: app)
    }

    @MainActor
    private func closeSheet(in app: XCUIApplication) {
        app.navigationBars["Filter"].buttons["Done"].tapWhenReady()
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
