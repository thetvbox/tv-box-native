import XCTest

final class HomeUITests: XCTestCase {
    private enum Show {
        static let bear = 136_315
        static let shogun = 126_308
        static let severance = 95_396
    }

    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchWatching(_ extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: extraArguments)
        app.waitForHome()
        XCTAssertTrue(app.buttons[AccessibilityID.Home.markNext(Show.bear)].waitForExistence(timeout: UITimeout.element))
        return app
    }

    @MainActor
    private func card(_ app: XCUIApplication, _ show: Int) -> XCUIElement {
        app.buttons[AccessibilityID.Home.card(show)]
    }

    @MainActor
    func testEachShowInProgressShowsItsNextEpisode() {
        let app = launchWatching()

        XCTAssertTrue(card(app, Show.bear).label.contains("Season 1, Episode 4"))
        XCTAssertTrue(card(app, Show.bear).label.contains("New Episode"))
        XCTAssertTrue(card(app, Show.shogun).waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(card(app, Show.shogun).label.contains("Season 1, Episode 1"))
        XCTAssertTrue(card(app, Show.severance).label.contains("airs"))
    }

    @MainActor
    func testMarkingTheNextEpisodeMovesTheCardOnAndCanBeUndone() {
        let app = launchWatching()

        app.buttons[AccessibilityID.Home.markNext(Show.bear)].tap()
        XCTAssertTrue(app.element(containing: "Marked The Bear S1 E4 watched").waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(waitForLabel(of: card(app, Show.bear), containing: "Season 1, Episode 5"))

        app.buttons[AccessibilityID.Undo.button].tap()
        XCTAssertTrue(waitForLabel(of: card(app, Show.bear), containing: "Season 1, Episode 4"))
    }

    @MainActor
    func testTheUpNextBarMarksTheNextEpisodeFromAnyTab() {
        let app = launchWatching()
        app.openTab("Profile")

        let upNext = app.buttons[AccessibilityID.Home.upNext]
        XCTAssertTrue(upNext.waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(upNext.label.contains("The Bear"))
        app.buttons[AccessibilityID.Home.upNextMark].tap()
        XCTAssertTrue(waitForLabel(of: upNext, containing: "Episode 5"))
    }

    @MainActor
    func testTheUpNextBarOpensTheShow() {
        let app = launchWatching()
        app.openTab("Profile")

        app.buttons[AccessibilityID.Home.upNext].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.tabBars.buttons["Home"].isSelected)
    }

    @MainActor
    func testRemovingAShowFromNowWatchingCanBeUndone() {
        let app = launchWatching()

        card(app, Show.bear).press(forDuration: UITimeout.longPress)
        app.buttons["Remove from Now Watching"].tapWhenReady()
        XCTAssertTrue(card(app, Show.bear).waitForNonExistence(timeout: UITimeout.element))

        app.buttons[AccessibilityID.Undo.button].tapWhenReady()
        XCTAssertTrue(card(app, Show.bear).waitForExistence(timeout: UITimeout.element))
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

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testAnEmptyHomeOffersToFindAShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        XCTAssertFalse(app.buttons[AccessibilityID.Home.upNext].exists)

        app.buttons[AccessibilityID.Home.findShow].tapWhenReady()

        XCTAssertTrue(app.otherElements[AccessibilityID.Search.trending].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    private func waitForLabel(of element: XCUIElement, containing text: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", text), object: element)
        return XCTWaiter.wait(for: [expectation], timeout: UITimeout.element) == .completed
    }
}
