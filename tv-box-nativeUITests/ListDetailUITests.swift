import XCTest

final class ListDetailUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAListsShowsOpenComeOffWithAnUndoAndCanBeReorderedAndTheListDeleted() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.openProfileList("Weekend Binges")
        XCTAssertTrue(app.anyElement(AccessibilityID.ListDetail.screen).appears(timeout: UITimeout.element))
        let andor = app.button(startingWith: "Andor")
        andor.tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.navigation))
        app.goBack()
        XCTAssertTrue(andor.waits(for: \.isHittable, toBe: true, timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "Short seasons for a lazy weekend.").exists)

        // A press while the page is still sliding back can land as a tap.
        app.waitForStillness()
        andor.press(forDuration: UITimeout.longPress)
        app.buttons["Remove from List"].tapWhenReady()
        XCTAssertTrue(andor.disappears(timeout: UITimeout.element))
        app.tapUndo()
        XCTAssertTrue(andor.appears(timeout: UITimeout.element))

        dragTheLastShowToTheTop(in: app)

        app.chooseFromOverflowMenu("Delete List")
        app.sheets.buttons["Delete List"].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.newList].appears(timeout: UITimeout.element))
        XCTAssertFalse(app.button(startingWith: "Weekend Binges").exists)
    }

    @MainActor
    private func dragTheLastShowToTheTop(in app: XCUIApplication) {
        let shows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "list-detail.show."))
        app.chooseFromOverflowMenu("Reorder Shows")
        let sheet = app.anyElement(AccessibilityID.ListDetail.reorderSheet)
        XCTAssertTrue(sheet.appears(timeout: UITimeout.element))
        let last = app.cells.element(boundBy: app.cells.count - 1)
        let name = last.staticTexts.firstMatch.label
        let handle = last.button(startingWith: "Reorder")
        handle.press(forDuration: UITimeout.longPress, thenDragTo: app.cells.element(boundBy: 0))
        XCTAssertTrue(app.cells.element(boundBy: 0).staticTexts[name].appears(timeout: UITimeout.element))
        app.buttons["Done"].tap()
        XCTAssertTrue(sheet.disappears(timeout: UITimeout.element))
        XCTAssertTrue(shows.element(boundBy: 0).waitForLabel(containing: name))
    }
}
