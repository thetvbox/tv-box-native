import XCTest

final class HomeUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchWatching(_ extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: extraArguments)
        app.waitForHome()
        XCTAssertTrue(card(app, ShowID.bear).waitForLabel(containing: "Season 1, Episode 4"))
        return app
    }

    @MainActor
    private func card(_ app: XCUIApplication, _ show: Int) -> XCUIElement {
        app.buttons[AccessibilityID.Home.card(show)]
    }

    @MainActor
    func testEveryTileShowsItsNextEpisodeAndCanMarkItOrLeaveWithAnUndo() {
        let app = launchWatching()
        let bear = card(app, ShowID.bear), shogun = card(app, ShowID.shogun)
        XCTAssertTrue(bear.label.contains("New Episode"))
        XCTAssertTrue(shogun.waitForLabel(containing: "Season 1, Episode 1"))
        XCTAssertTrue(card(app, ShowID.severance).waitForLabel(containing: "airs"), "A dated show waits in Airing Soon")

        app.markNextFromHome(bear, "S1, E4")
        XCTAssertTrue(app.element(containing: "Marked The Bear S1 E4 watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(bear.waitForLabel(containing: "Season 1, Episode 5"))
        app.tapUndo()
        XCTAssertTrue(bear.waitForLabel(containing: "Season 1, Episode 4"))

        bear.press(forDuration: UITimeout.longPress)
        app.buttons["Remove from Continue Watching"].tapWhenReady()
        XCTAssertTrue(bear.disappears(timeout: UITimeout.element))
        app.tapUndo()
        XCTAssertTrue(bear.appears(timeout: UITimeout.element))

        app.scroll(to: shogun)
        app.markNextFromHome(shogun, "S1, E1")
        XCTAssertTrue(shogun.waitForLabel(containing: "Season 1, Episode 2"))
    }

    @MainActor
    func testCaughtUpShowsWaitAndDatedOnesAppearInAiringSoon() {
        let app = launchWatching([UITestArgument.airing])

        XCTAssertTrue(card(app, ShowID.longWinter).waitForLabel(containing: "The Long Winter, All Caught Up"))
        XCTAssertTrue(card(app, ShowID.lighthouseKeepers).label.contains("airs"))
        XCTAssertTrue(card(app, ShowID.saltMarsh).label.contains("Episode 2, coming soon"))
        let airingSoon = app.otherElements[AccessibilityID.Home.airingSoon]
        app.scroll(toExisting: airingSoon)
        let severance = card(app, ShowID.severance), lighthouse = card(app, ShowID.lighthouseKeepers)
        XCTAssertLessThan(severance.frame.minY, lighthouse.frame.minY, "the soonest day comes first")
        XCTAssertTrue(airingSoon.staticTexts["Tomorrow"].exists, "the day stands over what airs then")

        let calendar = app.buttons[AccessibilityID.Home.addToCalendar(ShowID.severance)]
        app.scroll(to: calendar)
        calendar.tap()
        XCTAssertTrue(app.navigationBars["New Event"].appears(timeout: UITimeout.systemSheet))
    }

    @MainActor
    func testAnEpisodeAheadOfWhereYouAreIsInAiringSoonOnItsRealDay() {
        let app = launchWatching([UITestArgument.airing])

        XCTAssertTrue(card(app, ShowID.secondFairway).waitForLabel(containing: "Second Fairway, Season 1, Episode 2"))
        let ahead = app.buttons[AccessibilityID.Home.airing(ShowID.secondFairway)]
        app.scroll(to: ahead)
        XCTAssertTrue(ahead.label.contains("Second Fairway, Season 2 Finale · Episode 2, airs Tomorrow"), ahead.label)
        XCTAssertTrue(ahead.label.contains("3 episodes to watch first"), ahead.label)
        XCTAssertFalse(ahead.label.contains("The Last Green"), "the name of an episode you haven't reached stays out of sight")

        ahead.tap()

        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDetail.screen).appears(timeout: UITimeout.navigation))
        app.goBack()
        app.waitForHome()
    }

    @MainActor
    func testSeeAllOpensTheWholeWatchlistAndRemovesFromIt() {
        let app = launchWatching()
        let seeAll = app.buttons[AccessibilityID.Home.watchlistSeeAll]
        app.scroll(to: seeAll)
        seeAll.tap()

        let grid = app.anyElement(AccessibilityID.Watchlist.screen)
        XCTAssertTrue(grid.appears(timeout: UITimeout.navigation))
        let slowHorses = app.buttons[AccessibilityID.Watchlist.show(ShowID.slowHorses)]
        XCTAssertTrue(slowHorses.exists)
        // The search field tucks under the title until the grid is pulled down.
        grid.swipeDown()
        let search = app.searchFields.firstMatch
        search.tapAndType("Fleabag")
        XCTAssertTrue(app.element(containing: "No Results").appears(timeout: UITimeout.element))
        search.clearAndTypeText("Slow")
        XCTAssertTrue(slowHorses.appears(timeout: UITimeout.element))
        slowHorses.press(forDuration: UITimeout.longPress)
        app.buttons["Remove from Watchlist"].tapWhenReady()

        XCTAssertTrue(app.element(containing: "Nothing Saved for Later").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAHomeThatFailsToRefreshKeepsItsShowsAndSaysWhy() {
        let bearSeason = Fault.season(of: ShowID.bear)
        // The Bear's season is read more than once as Home loads, so every read fails.
        let bearFails = Array(repeating: [UILaunch.failArgument, bearSeason], count: 3).flatMap(\.self)
        let arguments = UILaunch.failArguments(Fault.home, after: 1) + bearFails
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.waitForHome()
        let bear = app.buttons[AccessibilityID.Home.card(ShowID.bear)]
        XCTAssertTrue(bear.waitForLabel(containing: "Couldn't load its episodes"))

        app.pullDown()

        XCTAssertTrue(app.element(containing: "You appear to be offline").appears(timeout: UITimeout.element))
        XCTAssertTrue(bear.exists)
    }

    @MainActor
    func testAnEmptyHomeOffersShowsToStartOrFind() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        XCTAssertFalse(app.otherElements[AccessibilityID.Home.continueWatching].exists)

        app.buttons[AccessibilityID.Home.startShow(ShowID.bear)].tapWhenReady()
        app.waitForHomeTile(ShowID.bear)
        XCTAssertFalse(app.anyElement(AccessibilityID.Home.firstShows).exists)
        app.tapUndo()
        XCTAssertTrue(app.buttons[AccessibilityID.Home.startShow(ShowID.bear)].appears(timeout: UITimeout.element))

        let find = app.buttons[AccessibilityID.Home.findShow]
        app.scroll(to: find)
        find.tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.topChart).appears(timeout: UITimeout.element))
    }
}
