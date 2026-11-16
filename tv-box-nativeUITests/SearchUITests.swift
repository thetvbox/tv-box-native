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
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "The Bear").exists)
        XCTAssertFalse(app.element(containing: "Severance").exists)
    }

    @MainActor
    func testASearchWithNoMatchesSaysSo() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        app.searchField().tapAndType("zzzz")
        XCTAssertTrue(app.element(containing: "No Results").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTappingAPosterOpensTheShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ShowDetail.screen].exists)
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.lists].exists)
    }

    @MainActor
    func testLongPressingAPosterSavesItForLaterAndTakesItOff() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        let poster = app.otherElements[AccessibilityID.Search.trending].buttons.firstMatch

        poster.press(forDuration: UITimeout.longPress)
        app.buttons["Add to Watchlist"].tapWhenReady()
        poster.press(forDuration: UITimeout.longPress)

        XCTAssertTrue(app.buttons["Remove from Watchlist"].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons["Share"].exists)
        app.buttons["Remove from Watchlist"].tap()
        XCTAssertTrue(app.element(containing: "from Watchlist").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testPickingAServiceSuggestionShowsItsPopularShows() {
        // Where Slow Horses streams arrives a moment late, so a search under the Hulu filter waits on it before narrowing.
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.ready, extraArguments: [UILaunch.slowArgument, "watchProviders(showID:)\(ShowID.slowHorses)"]
        )
        app.waitForHome()
        app.openSearch()

        app.searchField().tap()
        app.buttons["Hulu"].tapWhenReady()

        let browse = app.otherElements[AccessibilityID.Search.browse]
        XCTAssertTrue(browse.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts["Popular on Hulu"].exists)
        XCTAssertTrue(browse.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shōgun")).firstMatch.exists)
        XCTAssertFalse(browse.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch.exists)

        let field = app.searchField()
        field.tap()
        field.typeText("Slow")
        XCTAssertTrue(app.activityIndicators.firstMatch.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "No Matching Shows").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheFilterMenuNarrowsTheMatches() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        app.searchField().tapAndType("s")
        let results = app.otherElements[AccessibilityID.Search.results]
        XCTAssertTrue(results.appears(timeout: UITimeout.element))
        XCTAssertTrue(results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch.exists)

        app.buttons[AccessibilityID.Search.filters].tapWhenReady()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "War & Politics")).firstMatch.tapWhenReady()

        let severance = results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch
        XCTAssertTrue(severance.disappears(timeout: UITimeout.element))
        XCTAssertTrue(results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shōgun")).firstMatch.exists)

        app.buttons[AccessibilityID.Search.filters].tap()
        app.buttons["Clear Filters"].tapWhenReady()
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Search.filters].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "War & Politics")).firstMatch.tapWhenReady()
        let field = app.searchField()
        field.tap()
        field.typeText("ever")
        app.buttons[AccessibilityID.Search.clearFilters].tapWhenReady()
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testARecentSearchIsOneTapAway() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        let field = app.searchField()
        field.tapAndType("bear\n")
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears(timeout: UITimeout.element))
        field.clearAndTypeText("")
        app.buttons["bear"].tapWhenReady()

        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "The Bear").exists)
    }
}
