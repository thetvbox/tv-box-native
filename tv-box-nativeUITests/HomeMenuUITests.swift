import XCTest

final class HomeMenuUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func choose(_ action: String, on card: XCUIElement, in app: XCUIApplication) {
        // A press while the last menu is still closing, or the tile still redrawing, can land as a tap and open the show.
        card.waitForStillness()
        card.press(forDuration: UITimeout.longPress)
        app.buttons[action].tapWhenReady()
    }

    @MainActor
    func testTheCardMenuMarksTheNextEpisodeOnADayWithNoDateOrNowAndOpensTheShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        let card = app.buttons[AccessibilityID.Home.card(ShowID.bear)]
        XCTAssertTrue(card.appears(timeout: UITimeout.element))

        choose("Watched On…", on: card, in: app)
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()
        XCTAssertTrue(card.waitForLabel(containing: "Season 1, Episode 5"))
        choose("Watched, Date Unknown", on: card, in: app)
        XCTAssertTrue(card.waitForLabel(containing: "Season 1, Episode 6"))
        choose("Mark S1, E6 Watched", on: card, in: app)
        XCTAssertTrue(card.waitForLabel(containing: "Season 1, Episode 7"))
        choose("Go to Show", on: card, in: app)
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))

        app.openTab("Profile")
        app.showSection("Diary")
        // Matched in any case, since iOS 18 reads section headers in capitals.
        app.scroll(toExisting: app.element(mentioning: "Date Unknown"))
    }

    @MainActor
    func testAShowOnTheWatchlistShelfOpensAndItsMenuTakesItOffOrStartsIt() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        let watchlist = app.anyElement(AccessibilityID.Home.watchlist)
        app.scroll(toExisting: watchlist)
        let slowHorses = watchlist.button(containing: "Slow Horses")
        app.scroll(to: slowHorses)
        slowHorses.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
        app.goBack()
        XCTAssertTrue(slowHorses.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))

        choose("Remove from Watchlist", on: slowHorses, in: app)
        XCTAssertTrue(watchlist.disappears(timeout: UITimeout.element))
        app.tapUndo()
        XCTAssertTrue(slowHorses.appears(timeout: UITimeout.element))

        choose("Start Watching", on: slowHorses, in: app)
        XCTAssertTrue(watchlist.disappears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Home.card(ShowID.slowHorses)].waitForLabel(containing: "Season 1, Episode 1"))
    }

    @MainActor
    func testPlayLeavesForTheStreamingApp() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        let card = app.buttons[AccessibilityID.Home.card(ShowID.bear)]
        XCTAssertTrue(card.appears(timeout: UITimeout.element))

        card.press(forDuration: UITimeout.longPress)
        app.button(startingWith: "Play on").tapWhenReady()

        XCTAssertTrue(app.wait(for: .runningBackground, timeout: UITimeout.element), "Play opens the service's app")
    }

    @MainActor
    func testAnUndoThatCannotSaveSaysSo() {
        let app = UILaunch.failing(Fault.removeRow)
        app.waitForHome()
        let card = app.buttons[AccessibilityID.Home.card(ShowID.bear)]
        XCTAssertTrue(card.appears(timeout: UITimeout.element))

        choose("Remove from Continue Watching", on: card, in: app)
        app.tapUndo()

        XCTAssertTrue(app.element(containing: "Couldn't undo").appears(timeout: UITimeout.element))
    }
}
