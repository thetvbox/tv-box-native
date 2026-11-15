import XCTest

final class HomeUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchWatching(_ extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: extraArguments)
        app.waitForHome()
        XCTAssertTrue(app.buttons[AccessibilityID.Home.markNext(ShowID.bear)].appears(timeout: UITimeout.element))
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
        XCTAssertTrue(card(app, ShowID.severance).label.contains("airs"))
    }

    @MainActor
    func testMarkingTheNextEpisodeMovesTheCardOnAndCanBeUndone() {
        let app = launchWatching()

        app.buttons[AccessibilityID.Home.markNext(ShowID.bear)].tap()
        XCTAssertTrue(app.element(containing: "Marked The Bear S1 E4 watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(card(app, ShowID.bear).waitForLabel(containing: "Season 1, Episode 5"))

        app.buttons[AccessibilityID.Undo.button].tap()
        XCTAssertTrue(card(app, ShowID.bear).waitForLabel(containing: "Season 1, Episode 4"))
    }

    @MainActor
    func testTheUpNextBarMarksTheNextEpisodeFromAnyTab() {
        let app = launchWatching()
        app.openTab("Profile")

        let upNext = app.buttons[AccessibilityID.Home.upNext]
        XCTAssertTrue(upNext.appears(timeout: UITimeout.element))
        XCTAssertTrue(upNext.label.contains("The Bear"))
        app.buttons[AccessibilityID.Home.upNextMark].tap()
        XCTAssertTrue(upNext.waitForLabel(containing: "Episode 5"))
    }

    @MainActor
    func testTheUpNextBarOpensTheShow() {
        let app = launchWatching()
        app.openTab("Profile")

        app.buttons[AccessibilityID.Home.upNext].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.tabBars.buttons["Home"].isSelected)
    }

    @MainActor
    func testRemovingAShowFromNowWatchingCanBeUndone() {
        let app = launchWatching()

        card(app, ShowID.bear).press(forDuration: UITimeout.longPress)
        app.buttons["Remove from Now Watching"].tapWhenReady()
        XCTAssertTrue(card(app, ShowID.bear).disappears(timeout: UITimeout.element))

        app.buttons[AccessibilityID.Undo.button].tapWhenReady()
        XCTAssertTrue(card(app, ShowID.bear).appears(timeout: UITimeout.element))
    }

    @MainActor
    func testComingUpListsTheNextEpisodeStillToAir() {
        let app = launchWatching()
        let comingUp = app.otherElements[AccessibilityID.Home.comingUp]
        app.scroll(toExisting: comingUp)

        XCTAssertTrue(comingUp.buttons.element(boundBy: 0).label.contains("Severance"))
    }

    @MainActor
    func testAShowOnTheWatchlistOpensWithItsPage() {
        let app = launchWatching()
        let watchlist = app.scrollViews[AccessibilityID.Home.watchlist]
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
        slowHorses.press(forDuration: UITimeout.longPress)
        app.buttons["Remove from Watchlist"].tapWhenReady()

        XCTAssertTrue(app.element(containing: "Nothing Saved for Later").appears(timeout: UITimeout.element))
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
        XCTAssertFalse(app.buttons[AccessibilityID.Home.upNext].exists)

        app.buttons[AccessibilityID.Home.findShow].tapWhenReady()

        XCTAssertTrue(app.otherElements[AccessibilityID.Search.trending].appears(timeout: UITimeout.element))
    }
}
