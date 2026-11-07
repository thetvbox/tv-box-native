import XCTest

final class SignedInUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheTabBarReachesEverySection() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()

        app.openTab("Activity")
        XCTAssertTrue(app.navigationBars["Activity"].waitForExistence(timeout: UITimeout.navigation))
        app.openTab("Search")
        XCTAssertTrue(app.navigationBars["Search"].waitForExistence(timeout: UITimeout.navigation))
        app.openTab("Profile")
        XCTAssertTrue(app.navigationBars[UILaunch.sampleName].waitForExistence(timeout: UITimeout.navigation))
        app.openTab("Home")
        XCTAssertTrue(app.homeTitle().waitForExistence(timeout: UITimeout.navigation))
    }

    @MainActor
    func testSettingsShowsTheUsernameAndSignsOutAfterConfirming() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        XCTAssertTrue(app.element(containing: "@tarun").waitForExistence(timeout: UITimeout.navigation))
        app.buttons[AccessibilityID.Settings.signOut].tapWhenReady()
        let confirm = app.buttons.matching(
            NSPredicate(format: "label == %@ AND identifier != %@", "Sign Out", AccessibilityID.Settings.signOut)
        ).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: UITimeout.navigation))
        confirm.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testChoosingAnAppearanceSelectsIt() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        let system = app.buttons["System"]
        XCTAssertTrue(system.waitForExistence(timeout: UITimeout.navigation))
        XCTAssertTrue(system.isSelected)

        app.buttons["Dark"].tap()
        XCTAssertTrue(app.buttons["Dark"].isSelected)
        XCTAssertFalse(system.isSelected)
    }

    @MainActor
    func testSettingsOffersTheAppLockAndNotifications() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        XCTAssertTrue(app.switches[AccessibilityID.Settings.appLock].waitForExistence(timeout: UITimeout.navigation))
        XCTAssertEqual(app.switches[AccessibilityID.Settings.appLock].value as? String, "0")
        XCTAssertTrue(app.element(containing: "Delivered Quietly").exists)
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.notifications].exists)
    }

    @MainActor
    func testTurningOnNotificationsFromHomeHidesTheCard() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()

        let turnOn = app.buttons[AccessibilityID.Notifications.turnOn]
        XCTAssertTrue(turnOn.waitForExistence(timeout: UITimeout.element))
        turnOn.tap()
        XCTAssertTrue(turnOn.waitForNonExistence(timeout: UITimeout.navigation))
    }

    @MainActor
    func testNotNowHidesTheNotificationsCard() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()

        app.buttons[AccessibilityID.Notifications.notNow].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Notifications.turnOn].waitForNonExistence(timeout: UITimeout.navigation))
    }

    @MainActor
    func testALockedAppStaysCoveredUntilItIsUnlocked() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.locked)
        let unlock = app.buttons[AccessibilityID.Lock.unlock]
        XCTAssertTrue(unlock.waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts[AccessibilityID.Lock.title].exists)

        unlock.tap()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Lock.title].waitForExistence(timeout: UITimeout.navigation))
    }

    @MainActor
    func testTheBellShowsNewNotificationsAndOpeningThemMarksThemSeen() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()

        let bell = app.bell(labelled: "label BEGINSWITH %@", "Notifications, 2 new")
        XCTAssertTrue(bell.waitForExistence(timeout: UITimeout.navigation))

        bell.tap()
        XCTAssertTrue(app.element(containing: "@ada started following you").waitForExistence(timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "@ada rated Severance · 4.5★").exists)

        app.buttons["Close"].tap()
        XCTAssertTrue(app.bell(labelled: "label == %@", "Notifications").waitForExistence(timeout: UITimeout.navigation))
    }
}
