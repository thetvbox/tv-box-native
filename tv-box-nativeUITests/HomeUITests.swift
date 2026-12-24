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
    func testEachShowInProgressShowsItsNextEpisode() {
        let app = launchWatching()

        XCTAssertTrue(card(app, ShowID.bear).label.contains("Season 1, Episode 4"))
        XCTAssertTrue(card(app, ShowID.bear).label.contains("New Episode"))
        XCTAssertTrue(card(app, ShowID.shogun).appears(timeout: UITimeout.element))
        XCTAssertTrue(card(app, ShowID.shogun).label.contains("Season 1, Episode 1"))
        XCTAssertTrue(card(app, ShowID.severance).waitForLabel(containing: "airs"), "A dated show waits in Airing Soon")
    }

    @MainActor
    func testMarkingTheNextEpisodeMovesTheCardOnAndCanBeUndone() {
        let app = launchWatching()

        app.markNextFromHome(card(app, ShowID.bear), "S1, E4")
        XCTAssertTrue(app.element(containing: "Marked The Bear S1 E4 watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(card(app, ShowID.bear).waitForLabel(containing: "Season 1, Episode 5"))

        app.tapUndo()
        XCTAssertTrue(card(app, ShowID.bear).waitForLabel(containing: "Season 1, Episode 4"))
    }

    @MainActor
    func testEveryShowWithAnEpisodeWaitingCanBeMarkedFromItsTile() {
        let app = launchWatching()
        let shogun = card(app, ShowID.shogun)
        app.scroll(to: shogun)

        app.markNextFromHome(shogun, "S1, E1")

        XCTAssertTrue(shogun.waitForLabel(containing: "Season 1, Episode 2"))
    }

    @MainActor
    func testACardOpensItsShowOnTheNextEpisode() {
        let app = launchWatching()

        card(app, ShowID.bear).tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
        let next = app.buttons[AccessibilityID.ShowDetail.nextUp]
        XCTAssertTrue(next.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        XCTAssertTrue(next.waitForLabel(containing: "Up Next, Season 1, Episode 4"))
    }

    @MainActor
    func testEveryShowInProgressIsOnHomeAtOnce() {
        let app = launchWatching()
        let shogun = card(app, ShowID.shogun)
        app.scroll(to: shogun)

        shogun.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testRemovingAShowFromNowWatchingCanBeUndone() {
        let app = launchWatching()

        card(app, ShowID.bear).press(forDuration: UITimeout.longPress)
        app.buttons["Remove from Continue Watching"].tapWhenReady()
        XCTAssertTrue(card(app, ShowID.bear).disappears(timeout: UITimeout.element))

        app.tapUndo()
        XCTAssertTrue(card(app, ShowID.bear).appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAiringSoonListsTheNextEpisodeStillToAir() {
        let app = launchWatching()
        let airingSoon = app.otherElements[AccessibilityID.Home.airingSoon]
        app.scroll(toExisting: airingSoon)

        XCTAssertTrue(airingSoon.buttons.element(boundBy: 0).label.contains("Severance"))
    }

    @MainActor
    func testCaughtUpShowsWaitAndDatedOnesAppearInAiringSoon() {
        let app = launchWatching([UILaunch.airingArgument])

        XCTAssertTrue(card(app, ShowID.longWinter).waitForLabel(containing: "The Long Winter, All Caught Up"))
        XCTAssertTrue(card(app, ShowID.lighthouseKeepers).label.contains("airs"))
        XCTAssertTrue(card(app, ShowID.saltMarsh).label.contains("Episode 2, coming soon"))
        let airingSoon = app.otherElements[AccessibilityID.Home.airingSoon]
        app.scroll(toExisting: airingSoon)
        XCTAssertTrue(airingSoon.buttons.element(boundBy: 0).label.contains("Severance"))
        XCTAssertTrue(airingSoon.buttons.element(boundBy: 1).label.contains("Lighthouse Keepers"))

        airingSoon.buttons.element(boundBy: 1).press(forDuration: UITimeout.longPress)
        app.buttons["Add to Calendar"].tapWhenReady()
        XCTAssertTrue(app.buttons["Add to Calendar"].disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testAShowOnTheWatchlistOpensWithItsPage() {
        let app = launchWatching()
        let watchlist = app.descendants(matching: .any)[AccessibilityID.Home.watchlist].firstMatch
        app.scroll(toExisting: watchlist)

        let slowHorses = watchlist.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Slow Horses")).firstMatch
        app.scroll(to: slowHorses)
        slowHorses.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testSeeAllOpensTheWholeWatchlistAndRemovesFromIt() {
        let app = launchWatching()
        let seeAll = app.buttons[AccessibilityID.Home.watchlistSeeAll]
        app.scroll(to: seeAll)
        seeAll.tap()

        let grid = app.descendants(matching: .any)[AccessibilityID.Watchlist.screen]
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
        let bearSeason = "seasonDetail(showID:seasonNumber:)\(ShowID.bear)"
        // The Bear's season is read more than once as Home loads, so every read fails.
        let bearFails = Array(repeating: [UILaunch.failArgument, bearSeason], count: 3).flatMap(\.self)
        let arguments = UILaunch.failArguments(Fault.home, after: 1) + bearFails
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.waitForHome()
        let bear = app.buttons[AccessibilityID.Home.card(ShowID.bear)]
        XCTAssertTrue(bear.waitForLabel(containing: "Couldn't load its episodes"))

        app.pullToRefresh()

        XCTAssertTrue(app.element(containing: "You appear to be offline").appears(timeout: UITimeout.element))
        XCTAssertTrue(bear.exists)
    }

    @MainActor
    func testAListOnHomeOpensItsPage() {
        let app = launchWatching()

        app.openHomeList("Weekend Binges")

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ListDetail.screen].appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testAnEmptyHomeOffersToFindAShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        XCTAssertFalse(app.otherElements[AccessibilityID.Home.continueWatching].exists)

        app.buttons[AccessibilityID.Home.findShow].tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Search.topChart].firstMatch.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testATileOffersToPlayTheShowInItsStreamingApp() {
        let app = launchWatching()

        card(app, ShowID.bear).press(forDuration: UITimeout.longPress)

        let menuItem = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Play on")).firstMatch
        XCTAssertTrue(menuItem.appears(timeout: UITimeout.element))
    }
}
