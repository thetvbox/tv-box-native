import XCTest

extension XCUIApplication {
    /// Settings' page of what TV Box notifies about.
    @MainActor
    func openNotificationSettings() {
        openPage(AccessibilityID.Settings.notificationsPage, titled: "Notifications")
    }

    /// Settings' page of passkeys.
    @MainActor
    func openPasskeys() {
        openPage(AccessibilityID.Settings.passkeys, titled: "Passkeys")
    }

    @MainActor
    private func openPage(_ row: String, titled title: String) {
        let row = buttons[row]
        scroll(to: row)
        row.tap()
        XCTAssertTrue(navigationBars[title].appears(timeout: UITimeout.navigation))
    }

    /// Edit Profile, from the top of Settings.
    @MainActor
    func openEditProfile() {
        openSettings()
        buttons[AccessibilityID.Settings.editProfile].tapWhenReady()
        XCTAssertTrue(textFields[AccessibilityID.EditProfile.first].appears(timeout: UITimeout.navigation))
    }
}
