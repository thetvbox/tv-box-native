import XCTest

final class SearchUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSearchOpensOnAServicesOwnTopTenAndAnotherCanBePicked() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        let netflix = app.buttons[AccessibilityID.Search.serviceChip("netflix")]
        XCTAssertTrue(netflix.appears(timeout: UITimeout.element))
        XCTAssertTrue(netflix.isSelected)
        let top = app.descendants(matching: .any)[AccessibilityID.Search.topChart].firstMatch
        let shogun = top.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shōgun")).firstMatch
        XCTAssertTrue(shogun.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts["New on Netflix"].exists)

        let leaving = app.descendants(matching: .any)[AccessibilityID.Search.leaving].firstMatch
        app.scroll(to: leaving)
        XCTAssertTrue(app.element(containing: "Leaves").exists)
        app.scroll(to: app.otherElements[AccessibilityID.Search.trending])
        XCTAssertTrue(app.staticTexts["Trending This Week"].exists)
        app.scroll(to: app.element(containing: "Browse by Genre"))

        let apple = app.buttons[AccessibilityID.Search.serviceChip("apple")]
        app.scroll(to: apple, up: false)
        apple.tapWhenReady()
        XCTAssertTrue(apple.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        XCTAssertTrue(shogun.disappears(timeout: UITimeout.element))
        XCTAssertTrue(top.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Slow Horses")).firstMatch.exists)
        XCTAssertFalse(app.staticTexts["New on Netflix"].exists)
    }

    @MainActor
    func testTheTopTenHoldsItsPlaceWhileTheChartsLoad() {
        let slowCharts = [UILaunch.slowArgument, "charts(region:)"]
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: slowCharts + [UILaunch.motionArgument])
        app.openTab("Search")

        XCTAssertTrue(app.staticTexts["Top 10"].appears(timeout: UITimeout.navigation), "the section stands before its charts arrive")
        let netflix = app.buttons[AccessibilityID.Search.serviceChip("netflix")]
        XCTAssertFalse(netflix.exists, "the services are still breathing placeholders")
        XCTAssertTrue(netflix.appears(timeout: UITimeout.element))
        let top = app.descendants(matching: .any)[AccessibilityID.Search.topChart].firstMatch
        let shogun = top.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shōgun")).firstMatch
        XCTAssertTrue(shogun.appears(timeout: UITimeout.element))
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
        let watch = app.buttons[AccessibilityID.ShowDetail.watchOn]
        app.scroll(toExisting: watch)
        XCTAssertEqual(watch.label, "Watch on Apple TV")
    }

    @MainActor
    func testLongPressingAPosterSavesItForLaterAndTakesItOff() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        let poster = app.descendants(matching: .any)[AccessibilityID.Search.topChart].firstMatch.buttons.firstMatch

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
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Search.loading].firstMatch.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "No Matching Shows").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAFilterNarrowsTheMatchesAndComesOffOnItsOwnOrWithTheRest() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        app.searchField().tapAndType("s")
        let results = app.otherElements[AccessibilityID.Search.results]
        XCTAssertTrue(results.appears(timeout: UITimeout.element))
        XCTAssertTrue(results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch.exists)

        pickFilter("War & Politics", in: app)

        let severance = results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Severance")).firstMatch
        XCTAssertTrue(severance.disappears(timeout: UITimeout.element))
        XCTAssertTrue(results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Shōgun")).firstMatch.exists)

        app.buttons["Remove War & Politics"].tapWhenReady()
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))

        pickFilter("War & Politics", in: app)
        XCTAssertTrue(severance.disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Search.clearFilters].tapWhenReady()
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAGenreOnTheFrontPageBrowsesItsShows() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        let drama = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Drama")).firstMatch
        app.scroll(to: drama)
        drama.tap()

        XCTAssertTrue(app.otherElements[AccessibilityID.Search.browse].appears(timeout: UITimeout.element))
        // The genre's shows open at their top, not where the front page was scrolled to.
        XCTAssertTrue(app.element(containing: "Popular Shows").waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
    }

    /// Turns a filter on in the filter sheet, then closes it.
    @MainActor
    private func pickFilter(_ name: String, in app: XCUIApplication) {
        // iOS 18 takes a moment to fade the empty field's suggestions once typing starts, and a tap then lands on one.
        XCTAssertTrue(app.staticTexts["Streaming Services"].disappears(timeout: UITimeout.element))
        app.waitForStillness()
        let sheet = app.navigationBars["Filter"]
        for _ in 0..<UITimeout.retries where !sheet.exists {
            app.buttons[AccessibilityID.Search.filters].tapWhenReady()
            _ = sheet.appears(timeout: UITimeout.element)
        }
        app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch.flipWhenReady()
        app.navigationBars["Filter"].buttons["Done"].tap()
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
