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
        let genres = app.buttons[AccessibilityID.Search.allGenres]
        app.scroll(to: genres)
        genres.tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "More ")).firstMatch.tapWhenReady()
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
