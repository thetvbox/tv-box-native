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
        app.navigationBars["Filter"].buttons[AccessibilityID.Activity.clearFilters].tapWhenReady()
        closeSheet(in: app)
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testPickingOnlyYourselfShowsNothingBeingWatchedUntilTheFiltersAreCleared() {
        let app = openEveryone()
        app.buttons[AccessibilityID.Activity.seeAllWatching].tap()
        XCTAssertTrue(app.navigationBars["Watching Now"].appears(timeout: UITimeout.element))

        let filters = app.navigationBars["Watching Now"].buttons[AccessibilityID.Activity.filters]
        filters.tap()
        pick(UILaunch.sampleName, in: app)
        XCTAssertTrue(app.element(containing: "No Matching Shows").appears(timeout: UITimeout.element))

        filters.tap()
        app.navigationBars["Filter"].buttons[AccessibilityID.Activity.clearFilters].tapWhenReady()
        closeSheet(in: app)
        XCTAssertTrue(app.element(containing: "@grace · 5 of 8").appears(timeout: UITimeout.element))
    }

    /// Turns a person on in the filter sheet, then closes it.
    @MainActor
    private func pick(_ name: String, in app: XCUIApplication) {
        app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch.flipWhenReady()
        closeSheet(in: app)
    }

    @MainActor
    private func closeSheet(in app: XCUIApplication) {
        app.navigationBars["Filter"].buttons["Done"].tapWhenReady()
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
