import XCTest

final class SearchUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSearchShowsTrendingShowsBeforeTyping() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        XCTAssertTrue(app.staticTexts["Trending This Week"].exists)
        XCTAssertTrue(app.element(containing: "Severance").exists)
        XCTAssertTrue(app.element(containing: "The Bear").exists)
    }

    @MainActor
    func testTypingShowsOnlyTheMatchingShows() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        app.searchField().tapAndType("bear")
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "The Bear").exists)
        XCTAssertFalse(app.element(containing: "Severance").exists)
    }

    @MainActor
    func testASearchWithNoMatchesSaysSo() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        app.searchField().tapAndType("zzzz")
        XCTAssertTrue(app.element(containing: "No Results").waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testTappingAPosterOpensTheShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ShowDetail.screen].exists)
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.lists].exists)
    }
}
