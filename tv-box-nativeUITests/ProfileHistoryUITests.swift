import XCTest

final class ProfileHistoryUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testHistoryOrderedByServiceGroupsTheFinishedShows() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.showSection("History")
        let order = app.buttons[AccessibilityID.Profile.historyOrder]
        app.scroll(to: order)

        order.tap()
        app.buttons["Service"].tapWhenReady()

        let andor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch
        app.scroll(to: andor)
        XCTAssertTrue(andor.exists)
    }

    @MainActor
    func testAnEmptyProfileSaysWhatItsDiaryAndHistoryWillHold() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.ready)
        XCTAssertTrue(app.element(containing: "Nothing Logged Yet").appears(timeout: UITimeout.element))

        app.showSection("History")

        XCTAssertTrue(app.element(containing: "Nothing Finished Yet").appears(timeout: UITimeout.element))
    }
}
