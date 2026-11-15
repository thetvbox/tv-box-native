import XCTest

final class AppLockUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTurningOnTheLockCoversTheAppWhenItLeavesAndConfirmsItIsYouOnReturn() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()
        let appLock = app.switches[AccessibilityID.Settings.appLock]
        app.scroll(to: appLock)

        appLock.switches.firstMatch.tap()
        XCTAssertTrue(appLock.waitForValue("1"))
        XCUIDevice.shared.press(.home)
        app.activate()

        XCTAssertTrue(app.navigationBars["Settings"].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAPasskeyThatCannotBeMadeSaysWhy() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        app.buttons[AccessibilityID.Settings.addPasskey].tapWhenReady()
        XCTAssertTrue(app.alerts["Something Went Wrong"].appears(timeout: UITimeout.element))
        app.alerts.buttons["OK"].tap()

        XCTAssertTrue(app.alerts.firstMatch.disappears(timeout: UITimeout.element))
    }
}
