import XCTest

final class HomeMenuUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func choose(_ action: String, on card: XCUIElement, in app: XCUIApplication) {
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
        app.scroll(toExisting: app.element(containing: "Date Unknown"))
    }

    @MainActor
    func testAShowOnTheWatchlistShelfCanBeRemovedFromItsMenu() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        let watchlist = app.scrollViews[AccessibilityID.Home.watchlist]
        app.scroll(toExisting: watchlist)
        let slowHorses = watchlist.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Slow Horses")).firstMatch
        app.scroll(to: slowHorses)

        choose("Remove from Watchlist", on: slowHorses, in: app)

        XCTAssertTrue(watchlist.disappears(timeout: UITimeout.element))
    }
}
