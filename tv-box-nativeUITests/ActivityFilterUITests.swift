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

        app.navigationBars["Watching Now"].buttons[AccessibilityID.Activity.filters].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Ada Lovelace")).firstMatch.tapWhenReady()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()

        XCTAssertTrue(app.element(containing: "@grace · 5 of 8").disappears(timeout: UITimeout.element))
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
