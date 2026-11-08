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
        XCTAssertTrue(app.homeTitle(for: UILaunch.sampleName).waitForExistence(timeout: UITimeout.navigation))
    }

    @MainActor
    func testSettingsShowsTheUsernameAndSignsOutAfterConfirming() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        XCTAssertTrue(app.element(containing: "@tarun").waitForExistence(timeout: UITimeout.navigation))
        let signOut = app.buttons[AccessibilityID.Settings.signOut]
        app.scroll(to: signOut)
        signOut.tap()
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

        let system = app.buttons[AccessibilityID.Settings.appearance("system")]
        let dark = app.buttons[AccessibilityID.Settings.appearance("dark")]
        XCTAssertTrue(system.waitForExistence(timeout: UITimeout.navigation))
        XCTAssertTrue(system.isSelected)

        dark.tap()
        XCTAssertTrue(dark.isSelected)
        XCTAssertFalse(system.isSelected)
    }

    @MainActor
    func testSettingsOffersTheAppLockAndNotifications() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        let appLock = app.switches[AccessibilityID.Settings.appLock]
        app.scroll(to: appLock)
        XCTAssertEqual(appLock.value as? String, "0")
        let notificationSettings = app.buttons[AccessibilityID.Settings.notifications]
        app.scroll(to: notificationSettings)
        XCTAssertEqual(notificationSettings.label, "Notification Settings", "Signing in should have asked for notifications already")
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
