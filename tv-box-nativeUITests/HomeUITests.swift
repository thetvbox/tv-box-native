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

    /// Swipes Continue Watching along until a show's card is fully on screen.
    @MainActor
    private func reveal(_ app: XCUIApplication, _ card: XCUIElement) {
        let carousel = app.scrollViews[AccessibilityID.Home.nowWatching]
        var swipes = 0
        while !card.isHittable || card.frame.maxX > app.frame.maxX, swipes < UITimeout.swipes {
            carousel.swipeLeft(velocity: .slow)
            swipes += 1
        }
        XCTAssertTrue(card.isHittable)
    }

    @MainActor
    func testEachShowInProgressShowsItsNextEpisode() {
        let app = launchWatching()

        XCTAssertTrue(card(app, ShowID.bear).label.contains("Season 1, Episode 4"))
        XCTAssertTrue(card(app, ShowID.bear).label.contains("New Episode"))
        XCTAssertTrue(card(app, ShowID.shogun).appears(timeout: UITimeout.element))
        XCTAssertTrue(card(app, ShowID.shogun).label.contains("Season 1, Episode 1"))
        XCTAssertFalse(card(app, ShowID.severance).exists, "A show whose next episode has a date waits in Coming Up instead")
    }

    @MainActor
    func testMarkingTheNextEpisodeMovesTheCardOnAndCanBeUndone() {
        let app = launchWatching()

        app.buttons[AccessibilityID.Home.markNext(ShowID.bear)].tap()
        XCTAssertTrue(app.element(containing: "Marked The Bear S1 E4 watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(card(app, ShowID.bear).waitForLabel(containing: "Season 1, Episode 5"))

        // The toast slides up from the tab bar, so it's tapped once it has come to rest rather than where it started.
        let undo = app.buttons[AccessibilityID.Undo.button]
        undo.waitForStillness()
        undo.tap()
        XCTAssertTrue(card(app, ShowID.bear).waitForLabel(containing: "Season 1, Episode 4"))
    }

    @MainActor
    func testEveryShowWithAnEpisodeWaitingHasItsOwnCheck() {
        let app = launchWatching()
        let shogun = card(app, ShowID.shogun)
        reveal(app, shogun)

        app.buttons[AccessibilityID.Home.markNext(ShowID.shogun)].tap()

        XCTAssertTrue(shogun.waitForLabel(containing: "Season 1, Episode 2"))
    }

    @MainActor
    func testACardOpensItsShowOnTheNextEpisode() {
        let app = launchWatching()

        card(app, ShowID.bear).tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
        let next = app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 4)]
        XCTAssertTrue(next.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element), "The page never scrolled to the next episode")
    }

    @MainActor
    func testEveryShowWaitingIsInContinueWatching() {
        let app = launchWatching()
        let shogun = card(app, ShowID.shogun)
        reveal(app, shogun)

        shogun.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testRemovingAShowFromNowWatchingCanBeUndone() {
        let app = launchWatching()

        card(app, ShowID.bear).press(forDuration: UITimeout.longPress)
        app.buttons["Remove from Continue Watching"].tapWhenReady()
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
    func testCaughtUpShowsWaitAndDatedOnesAppearOnlyInComingUp() {
        let app = launchWatching([UILaunch.airingArgument])

        XCTAssertTrue(card(app, ShowID.longWinter).waitForLabel(containing: "The Long Winter, All Caught Up"))
        XCTAssertFalse(card(app, ShowID.lighthouseKeepers).exists)
        let comingUp = app.otherElements[AccessibilityID.Home.comingUp]
        app.scroll(toExisting: comingUp)
        XCTAssertTrue(comingUp.buttons.element(boundBy: 0).label.contains("Severance"))
        XCTAssertTrue(comingUp.buttons.element(boundBy: 1).label.contains("Lighthouse Keepers"))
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
        XCTAssertFalse(app.scrollViews[AccessibilityID.Home.nowWatching].exists)

        app.buttons[AccessibilityID.Home.findShow].tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Search.topChart].firstMatch.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testContinueWatchingOffersToPlayTheShowInItsStreamingApp() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()

        let play = app.buttons[AccessibilityID.Home.play(ShowID.bear)]
        XCTAssertTrue(play.appears(timeout: UITimeout.element))
        XCTAssertTrue(play.label.hasPrefix("Play on"))
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].press(forDuration: UITimeout.longPress)
        let menuItem = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Play on")).firstMatch
        XCTAssertTrue(menuItem.appears(timeout: UITimeout.element))
    }
}
