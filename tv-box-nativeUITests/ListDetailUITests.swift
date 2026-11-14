import XCTest

final class ListDetailUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Opens your Weekend Binges list from the Lists section of Profile.
    @MainActor
    private func openList() -> XCUIApplication {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.scroll(to: app.buttons["Lists"])
        app.buttons["Lists"].tap()
        let list = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Weekend Binges")).firstMatch
        app.scroll(to: list)
        list.tap()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ListDetail.screen].appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testRemovingAShowFromTheListCanBeUndone() {
        let app = openList()
        let andor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch
        XCTAssertTrue(andor.appears(timeout: UITimeout.element))

        andor.press(forDuration: UITimeout.longPress)
        app.buttons["Remove from List"].tapWhenReady()

        XCTAssertTrue(andor.disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Undo.button].tapWhenReady()
        XCTAssertTrue(andor.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testDeletingTheListAsksFirstThenGoesBackToTheLists() {
        let app = openList()

        app.buttons[AccessibilityID.ListDetail.more].tap()
        app.buttons["Delete List"].tapWhenReady()
        app.sheets.buttons["Delete List"].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.Profile.newList].appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Weekend Binges")).firstMatch.exists)
    }
}
