import XCTest

/// Changing your name in Settings, now that a new account doesn't ask for one.
final class NameSettingsUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openName(_ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome(of: "Jordan")
        app.openSettings()
        app.buttons[AccessibilityID.Settings.name].tapWhenReady()
        XCTAssertTrue(app.textFields[AccessibilityID.NameSettings.first].appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testANewDisplayNameSavesOnTheNextTryAndShowsAtOnce() {
        let app = openName([UILaunch.failArgument, Fault.saveNames])
        let save = app.buttons[AccessibilityID.NameSettings.save]
        XCTAssertFalse(save.isEnabled)
        app.textFields[AccessibilityID.NameSettings.first].clearAndTypeText("Ada\n")
        app.typeText("\n")
        app.typeText("Countess\n")
        save.tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        save.tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.Settings.name].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Ada Lee").exists)
        app.navigationBars["Settings"].buttons["Close"].tap()
        app.openTab("Home")
        app.waitForHome(of: "Countess")
    }

    @MainActor
    func testTheNamePagePassesTheAudit() throws {
        try audit(openName())
    }

    @MainActor
    func testTheNamePagePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: UILaunch.darkLargestArguments)
        app.waitForHome()
        app.openSettings()
        let name = app.buttons[AccessibilityID.Settings.name]
        app.scroll(to: name)
        name.tap()
        XCTAssertTrue(app.textFields[AccessibilityID.NameSettings.first].appears(timeout: UITimeout.element))
        try audit(app)
    }
}
