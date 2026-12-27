import XCTest

/// Saying where someone already is in a show they've just started.
final class PartwayUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func startSeverance(_ extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: extraArguments)
        app.waitForHome()
        app.buttons[AccessibilityID.Home.startShow(ShowID.severance)].tapWhenReady()
        app.waitForHomeTile(ShowID.severance)
        return app
    }

    @MainActor
    private func turn(_ wheel: String, to value: String, in app: XCUIApplication) {
        let place = wheel == AccessibilityID.Partway.season ? 0 : 1
        XCTAssertTrue(app.pickerWheels.element(boundBy: place).appears(timeout: UITimeout.element))
        app.pickerWheels.element(boundBy: place).adjust(toPickerWheelValue: value)
        app.waitForStillness()
    }

    @MainActor
    func testStartingAtSeasonTwoMarksEverythingBeforeItAndCanBeUndone() {
        let app = startSeverance()
        app.buttons[AccessibilityID.Home.card(ShowID.severance)].tap()
        app.buttons[AccessibilityID.Partway.open].tapWhenReady()
        let save = app.buttons[AccessibilityID.Partway.save]
        XCTAssertTrue(save.appears(timeout: UITimeout.element))
        XCTAssertFalse(save.isEnabled, "Nothing comes before the first episode")
        turn(AccessibilityID.Partway.season, to: "Season 2", in: app)
        turn(AccessibilityID.Partway.episode, to: "Episode 4", in: app)
        XCTAssertTrue(app.element(containing: "Marks 12 episodes as watched").appears(timeout: UITimeout.element))
        save.tap()

        XCTAssertTrue(app.element(containing: "Marked 12 episodes watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.showLead.waitForLabel(containing: "Season 2, Episode 4"))
        XCTAssertFalse(app.buttons[AccessibilityID.Partway.open].exists)
        app.tapUndo()
        XCTAssertTrue(app.buttons[AccessibilityID.Partway.open].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testATilesMenuAsksTooAndEverythingSoFarCanBeSeen() {
        let app = startSeverance()
        let tile = app.buttons[AccessibilityID.Home.card(ShowID.severance)]
        XCTAssertTrue(tile.waitForLabel(containing: "Season 1, Episode 1"))
        tile.press(forDuration: UITimeout.longPress)
        app.buttons["Already Partway Through?"].tapWhenReady()
        app.buttons[AccessibilityID.Partway.everything].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Marked 18 episodes watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(tile.waitForLabel(containing: "airs"))
    }

    @MainActor
    func testTheSheetPassesTheAuditInDarkMode() throws {
        let app = startSeverance(UILaunch.darkModeArguments)
        app.buttons[AccessibilityID.Home.card(ShowID.severance)].tap()
        app.buttons[AccessibilityID.Partway.open].tapWhenReady()
        XCTAssertTrue(app.pickerWheels.firstMatch.appears(timeout: UITimeout.element))
        // A sheet at less than its full height draws a little smaller, and a wheel keeps its rows to one size.
        try audit(app, skipping: [.dynamicType, .textClipped])
    }
}
