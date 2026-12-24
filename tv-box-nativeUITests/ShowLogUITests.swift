import XCTest

final class ShowLogUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private let today = Date.now.formatted(.dateTime.day().month(.wide).year())

    @MainActor
    private func openAndor() -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("Andor")
        app.otherElements[AccessibilityID.Search.results].buttons.firstMatch.tapWhenReady()
        XCTAssertTrue(app.showLead.appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    private func logRewatch(_ app: XCUIApplication, choice: String) {
        let log = app.buttons[AccessibilityID.ShowDetail.logRewatch]
        app.scroll(to: log)
        log.tap()
        app.buttons[choice].tapWhenReady()
    }

    @MainActor
    func testFinishingOnAChosenDayOpensARewatchLogThatTakesTodayOrADay() {
        let app = openAndor()
        app.chooseFromOverflowMenu("Mark All Watched")
        app.buttons["On a Date…"].tapWhenReady()
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Marked 4 episodes watched").appears(timeout: UITimeout.element))

        logRewatch(app, choice: "Today")
        logRewatch(app, choice: "On a Date…")
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()

        let rewatches = app.cells.containing(NSPredicate(format: "label == %@", today))
        app.scroll(toExisting: rewatches.element(boundBy: 1))
        XCTAssertTrue(UIWait.until(UITimeout.element) { rewatches.count == 2 })
    }

    @MainActor
    func testARewatchCanBeDeletedAndTheDateSheetClosedWithoutSaving() {
        let app = openAndor()
        app.chooseFromOverflowMenu("Mark All Watched")
        app.buttons["Today"].tapWhenReady()
        logRewatch(app, choice: "On a Date…")
        app.buttons["Close"].tapWhenReady()
        logRewatch(app, choice: "Today")

        let row = app.cells.containing(NSPredicate(format: "label == %@", today)).firstMatch
        app.scroll(to: row)
        row.swipeLeft()
        app.tapSwipeAction("Delete")

        XCTAssertTrue(row.disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testAShowSeenBeforeWithMoreToWatchLogsARewatchFromItsMenu() {
        let app = openAndor()
        app.chooseFromOverflowMenu("Mark All Watched")
        app.buttons["Today"].tapWhenReady()
        logRewatch(app, choice: "Today")
        let episode = app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 1)]
        app.scroll(clearOfTabBar: episode)
        episode.tap()
        XCTAssertTrue(episode.waitForValue("Not watched"))

        app.chooseFromOverflowMenu("Log Rewatch…")
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()

        let rewatches = app.cells.containing(NSPredicate(format: "label == %@", today))
        app.scroll(to: rewatches.element(boundBy: 1), up: false)
    }

    @MainActor
    func testADroppedShowWaitsOnTheProfileToBePickedBackUp() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openShow("Shōgun")
        app.chooseFromOverflowMenu("Drop Show")

        app.openTab("Profile")
        app.showSection("Dropped")
        let shogun = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Shōgun")).firstMatch
        XCTAssertTrue(shogun.appears(timeout: UITimeout.element))
        shogun.swipeLeft()
        app.tapSwipeAction("Pick Back Up")

        XCTAssertTrue(app.element(containing: "Nothing Dropped").appears(timeout: UITimeout.element))
    }
}
