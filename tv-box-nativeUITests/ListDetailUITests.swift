import XCTest

final class ListDetailUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openList() -> XCUIApplication {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.openProfileList("Weekend Binges")
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ListDetail.screen].appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testRemovingAShowFromTheListCanBeUndone() {
        let app = openList()
        let andor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch
        XCTAssertTrue(andor.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Short seasons for a lazy weekend.").exists)

        andor.press(forDuration: UITimeout.longPress)
        app.buttons["Remove from List"].tapWhenReady()

        XCTAssertTrue(andor.disappears(timeout: UITimeout.element))
        app.tapUndo()
        XCTAssertTrue(andor.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAShowOpensFromTheListAndBackLeavesTheListAsItWas() {
        let app = openList()
        let andor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch
        andor.tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.navigation))

        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(andor.appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "Short seasons for a lazy weekend.").exists)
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
