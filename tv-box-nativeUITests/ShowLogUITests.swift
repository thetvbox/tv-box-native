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
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.lists].appears(timeout: UITimeout.element))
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
        let markAll = app.buttons[AccessibilityID.ShowDetail.markAll]
        app.scroll(to: markAll)
        markAll.tap()
        app.buttons["On a Date…"].tapWhenReady()
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Marked 4 episodes watched").appears(timeout: UITimeout.element))

        logRewatch(app, choice: "Today")
        logRewatch(app, choice: "On a Date…")
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()

        let rewatches = app.cells.containing(NSPredicate(format: "label == %@", today))
        XCTAssertTrue(UIWait.until(UITimeout.element) { rewatches.count == 2 })
    }

    @MainActor
    func testARewatchCanBeDeletedAndTheDateSheetClosedWithoutSaving() {
        let app = openAndor()
        let markAll = app.buttons[AccessibilityID.ShowDetail.markAll]
        app.scroll(to: markAll)
        markAll.tap()
        app.buttons["Today"].tapWhenReady()
        logRewatch(app, choice: "On a Date…")
        app.buttons["Close"].tapWhenReady()
        logRewatch(app, choice: "Today")

        let row = app.cells.containing(NSPredicate(format: "label == %@", today)).firstMatch
        app.scroll(to: row)
        row.swipeLeft()
        app.buttons["Delete"].tapWhenReady()

        XCTAssertTrue(row.disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testADroppedShowWaitsOnTheProfileToBePickedBackUp() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openShow("Shōgun")
        app.cells.buttons["More"].firstMatch.tapWhenReady()
        app.cells.buttons["Less"].firstMatch.tapWhenReady()
        app.buttons[AccessibilityID.ShowDetail.more].tapWhenReady()
        app.buttons["Drop Show"].tapWhenReady()
        XCTAssertTrue(app.buttons["Drop Show"].disappears(timeout: UITimeout.element))

        app.openTab("Profile")
        app.showSection("Dropped")
        let shogun = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Shōgun")).firstMatch
        XCTAssertTrue(shogun.appears(timeout: UITimeout.element))
        shogun.swipeLeft()
        app.buttons["Pick Back Up"].tapWhenReady()

        XCTAssertTrue(app.element(containing: "Nothing Dropped").appears(timeout: UITimeout.element))
    }
}
