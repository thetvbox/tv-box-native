import XCTest

extension ScreenTourUITests {
    /// What's New, then Settings, its pages, Credits, a problem report, and the lock.
    @MainActor
    func testSettings() {
        let app = launch(UILaunch.Scenario.watching, UILaunch.updatedArguments)
        app.waitForHome()
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.whatsNewContinue].appears())
        capture(app, "43-whats-new")
        app.buttons[AccessibilityID.Settings.whatsNewContinue].tap()
        app.openSettings()
        capture(app, "44-settings")
        app.buttons[AccessibilityID.Settings.editProfile].tapWhenReady()
        XCTAssertTrue(app.textFields[AccessibilityID.EditProfile.first].appears())
        capture(app, "44a-edit-profile")
        app.buttons[AccessibilityID.EditProfile.cancel].tap()
        app.openPasskeys()
        XCTAssertTrue(app.element(containing: "Apple Passwords").appears())
        capture(app, "44c-passkeys")
        app.buttons[AccessibilityID.Passkeys.remove].tap()
        app.buttons.matching(identifier: AccessibilityID.Passkeys.confirmRemove).firstMatch.tapWhenReady()
        app.waitForStillness()
        capture(app, "44d-no-passkeys")
        back(app)
        app.openNotificationSettings()
        capture(app, "44b-settings-notifications")
        back(app)
        let credits = app.buttons[AccessibilityID.Settings.credits]
        app.scroll(to: credits, limit: UITimeout.longPageSwipes)
        capture(app, "45-settings-about")
        app.scroll(to: credits, limit: UITimeout.longPageSwipes)
        credits.tap()
        capture(app, "46-credits")
        back(app)
        let report = app.buttons[AccessibilityID.Settings.reportProblem]
        // Looked for ahead first: at the largest text sizes the list comes back from Credits higher up than it was left.
        app.scroll(to: report, limit: UITimeout.longPageSwipes)
        report.tap()
        XCTAssertTrue(app.textFields[AccessibilityID.Settings.reportTitle].appears())
        capture(app, "46a-report-problem")

        let locked = launch(UILaunch.Scenario.locked)
        locked.waitForLockScreen()
        capture(locked, "47-lock")
    }
}
