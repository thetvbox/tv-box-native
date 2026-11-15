import XCTest

final class ActivityFilterUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openEveryone() -> XCUIApplication {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching)
        app.buttons["Everyone"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testPickingSomeoneNarrowsWhatEveryoneIsWatchingToThem() {
        let app = openEveryone()
        app.buttons[AccessibilityID.Activity.seeAllWatching].tap()
        XCTAssertTrue(app.navigationBars["Watching Now"].appears(timeout: UITimeout.element))

        let filters = app.navigationBars["Watching Now"].buttons[AccessibilityID.Activity.filters]
        let grace = app.element(containing: "@grace · 5 of 8")
        filters.tap()
        pick("Ada Lovelace", in: app)
        XCTAssertTrue(grace.disappears(timeout: UITimeout.element))

        filters.tap()
        app.buttons[AccessibilityID.Activity.clearFilters].tapWhenReady()
        closeMenu(in: app)
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testPickingOnlyYourselfShowsNothingBeingWatchedUntilTheFiltersAreCleared() {
        let app = openEveryone()
        app.buttons[AccessibilityID.Activity.seeAllWatching].tap()
        XCTAssertTrue(app.navigationBars["Watching Now"].appears(timeout: UITimeout.element))

        app.navigationBars["Watching Now"].buttons[AccessibilityID.Activity.filters].tap()
        pick(UILaunch.sampleName, in: app)
        XCTAssertTrue(app.element(containing: "No Matching Shows").appears(timeout: UITimeout.element))

        app.buttons[AccessibilityID.Activity.clearFilters].tap()
        XCTAssertTrue(app.element(containing: "@grace · 5 of 8").appears(timeout: UITimeout.element))
    }

    /// Toggles a person in the open filter menu, which stays open, then closes it.
    @MainActor
    private func pick(_ name: String, in app: XCUIApplication) {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch.tapWhenReady()
        closeMenu(in: app)
    }

    /// Taps the title, away from the menu and the posters, so the tap only closes the menu.
    @MainActor
    private func closeMenu(in app: XCUIApplication) {
        app.navigationBars["Watching Now"].staticTexts["Watching Now"].tap()
    }

    @MainActor
    func testALongPressFollowsAndUnfollowsSomeoneAndComparesWithThem() {
        let app = openEveryone()
        let row = app.element(containing: "Ada Lovelace finished Andor")

        row.press(forDuration: UITimeout.longPress)
        app.buttons["Follow @ada"].tapWhenReady()
        row.press(forDuration: UITimeout.longPress)
        app.buttons["Unfollow @ada"].tapWhenReady()
        row.press(forDuration: UITimeout.longPress)
        app.buttons["Compare with @ada"].tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Compare.match].appears(timeout: UITimeout.element))
    }
}
