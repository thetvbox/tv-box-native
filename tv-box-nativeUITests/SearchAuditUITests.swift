import XCTest

final class SearchAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    // Poster grids take fewer columns as text grows, which the audit reads as text that stops growing, so these skip it.
    @MainActor
    func testSearchPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testSearchSuggestionsPassTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: UILaunch.darkModeArguments)
        app.waitForHome()
        app.openSearch()
        app.searchField().tap()
        XCTAssertTrue(app.buttons["Hulu"].appears(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testSearchResultsPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("bear\n")
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.keyboards.firstMatch.disappears(timeout: UITimeout.navigation))
        try audit(app)
    }

    @MainActor
    func testTuningPicksPassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkModeArguments)
        app.waitForHome()
        app.openSearch()
        app.buttons[AccessibilityID.Search.tunePicks].tapWhenReady()
        XCTAssertTrue(app.buttons["Horror"].firstMatch.appears(timeout: UITimeout.element))
        // Pulled up to its full height, where the audit reads its words on the sheet itself rather than through half a sheet of glass.
        let bar = app.navigationBars["Tune Picks"]
        let top = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: UITapSpot.middle, dy: 0))
        let half = bar.frame.minY
        bar.coordinate(withNormalizedOffset: CGVector(dx: UITapSpot.middle, dy: 0)).press(forDuration: UITimeout.poll, thenDragTo: top)
        XCTAssertTrue(UIWait.until(UITimeout.element) { bar.frame.minY < half / 2 })
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testShowDetailPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testShowDetailPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openShow()
        try audit(app)
    }
}
