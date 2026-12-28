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
        let top = app.anyElement(AccessibilityID.Search.topChart)
        let shogun = top.button(containing: "Shōgun")
        XCTAssertTrue(shogun.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts["New on Netflix"].exists)

        let leaving = app.anyElement(AccessibilityID.Search.leaving)
        app.scroll(to: leaving)
        XCTAssertTrue(app.element(containing: "Leaves").exists)
        app.scroll(to: app.otherElements[AccessibilityID.Search.trending])
        XCTAssertTrue(app.staticTexts["Trending This Week"].exists)
        XCTAssertFalse(app.anyElement(AccessibilityID.Search.popular).exists, "too few members yet")
        app.scroll(to: app.element(containing: "Browse by Genre"))

        let apple = app.buttons[AccessibilityID.Search.serviceChip("apple")]
        app.scroll(to: apple, up: false)
        apple.tapWhenReady()
        XCTAssertTrue(apple.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        XCTAssertTrue(shogun.disappears(timeout: UITimeout.element))
        XCTAssertTrue(top.button(containing: "Slow Horses").exists)
        XCTAssertFalse(app.staticTexts["New on Netflix"].exists)
    }

    @MainActor
    func testWhatMembersWatchedShowsTotalsAndNobodysName() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSearch()
        let popular = app.anyElement(AccessibilityID.Search.popular)
        app.scroll(to: popular)
        XCTAssertTrue(popular.button(containing: "24 members").exists)
        XCTAssertFalse(popular.button(containing: "Grace").exists)
        popular.button(containing: "Severance").tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheTopTenHoldsItsPlaceWhileTheChartsLoad() {
        let slowCharts = [UILaunch.slowArgument, Fault.charts]
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: slowCharts + [UITestArgument.motion])
        app.openTab("Search")

        XCTAssertTrue(app.staticTexts["Top 10"].appears(timeout: UITimeout.navigation), "the section stands before its charts arrive")
        let netflix = app.buttons[AccessibilityID.Search.serviceChip("netflix")]
        XCTAssertFalse(netflix.exists, "the services are still breathing placeholders")
        XCTAssertTrue(netflix.appears(timeout: UITimeout.element))
        let top = app.anyElement(AccessibilityID.Search.topChart)
        let shogun = top.button(containing: "Shōgun")
        XCTAssertTrue(shogun.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testLongPressingAPosterSavesItForLaterTakesItOffOrStartsIt() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        let poster = app.anyElement(AccessibilityID.Search.topChart).buttons.firstMatch

        poster.press(forDuration: UITimeout.longPress)
        app.buttons["Add to Watchlist"].tapWhenReady()
        poster.press(forDuration: UITimeout.longPress)

        XCTAssertTrue(app.buttons["Remove from Watchlist"].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons["Share"].exists)
        app.buttons["Remove from Watchlist"].tap()
        XCTAssertTrue(app.element(containing: "from Watchlist").appears(timeout: UITimeout.element))

        poster.press(forDuration: UITimeout.longPress)
        app.buttons["Start Watching"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "to Continue Watching").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testPickingAServiceSuggestionShowsItsPopularShows() {
        // Where Slow Horses streams arrives a moment late, so a search under the Hulu filter waits on it before narrowing.
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.ready, extraArguments: [UILaunch.slowArgument, Fault.whereItStreams(ShowID.slowHorses)]
        )
        app.waitForHome()
        app.openSearch()

        app.searchField().tap()
        app.buttons["Hulu"].tapWhenReady()

        let browse = app.otherElements[AccessibilityID.Search.browse]
        XCTAssertTrue(browse.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts["Popular on Hulu"].exists)
        XCTAssertTrue(browse.button(containing: "Shōgun").exists)
        XCTAssertFalse(browse.button(containing: "Severance").exists)

        let field = app.searchField()
        field.tap()
        field.typeText("Slow")
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.loading).appears(timeout: UITimeout.element))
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
        XCTAssertTrue(results.button(containing: "Severance").exists)

        pickFilter("War & Politics", in: app)

        let severance = results.button(containing: "Severance")
        XCTAssertTrue(severance.disappears(timeout: UITimeout.element))
        XCTAssertTrue(results.button(containing: "Shōgun").exists)

        app.buttons["Remove War & Politics"].tapWhenReady()
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))

        pickFilter("War & Politics", in: app)
        XCTAssertTrue(severance.disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Search.clearFilters].tapWhenReady()
        XCTAssertTrue(severance.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAShowOnManyServicesFiltersByTheOnesMostPeopleHaveThenTheRest() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("Andor\n")
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Search.filters].tapWhenReady()
        let last = app.buttons[AccessibilityID.Choice.service("Shudder")]
        let all = app.buttons[AccessibilityID.Choice.allServices]
        app.scroll(to: all)
        XCTAssertFalse(last.exists)

        all.tap()

        XCTAssertTrue(last.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAGenreOnTheFrontPageBrowsesItsShows() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()

        let drama = app.button(startingWith: "Drama")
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
        app.buttons[AccessibilityID.Choice.chip(name)].tapWhenReady()
        app.navigationBars["Filter"].buttons["Done"].tap()
    }

    @MainActor
    func testTypingShowsOnlyTheMatchesOrSaysThereAreNoneAndARecentSearchIsOneTapAway() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        let field = app.searchField()
        let results = app.otherElements[AccessibilityID.Search.results]

        field.tapAndType("bear\n")
        XCTAssertTrue(results.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "The Bear").exists)
        XCTAssertFalse(app.element(containing: "Severance").exists)

        field.clearAndTypeText("zzzz")
        XCTAssertTrue(app.element(containing: "No Results").appears(timeout: UITimeout.element))

        field.clearAndTypeText("")
        app.buttons["bear"].tapWhenReady()
        XCTAssertTrue(results.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "The Bear").exists)
    }
}
