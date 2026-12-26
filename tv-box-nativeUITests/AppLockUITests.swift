import XCTest

final class AppLockUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTurningOnTheLockAsksFirstAndReturnsToWhereYouWere() {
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
    func testWithoutAPasscodeTheLockIsOffAndSaysHowToSetOne() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UITestArgument.noPasscode])
        app.waitForHome()
        app.openSettings()
        let appLock = app.switches[AccessibilityID.Settings.appLock]
        app.scroll(to: appLock)

        XCTAssertFalse(appLock.isEnabled)
        XCTAssertTrue(app.element(containing: "Set a passcode for this iPhone").exists)
    }

    @MainActor
    func testALockedAppStaysCoveredWhenUnlockingIsRefused() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.locked)
        app.waitForLockScreen()

        app.buttons[AccessibilityID.Lock.unlock].tap()

        XCTAssertTrue(app.buttons[AccessibilityID.Lock.unlock].waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        XCTAssertFalse(app.homeScreen.exists)
    }
}
