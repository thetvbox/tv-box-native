import XCTest

/// Every page between signing in and Home, for a new account and for an older one missing its birthday.
extension ScreenTourUITests {
    @MainActor
    func testSettingUpTheAccount() {
        let app = launch(UILaunch.Scenario.needsAccount)
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears())
        capture(app, "05-create-account")
        app.fillInNewAccount(username: "ada")
        capture(app, "06-create-account-filled")
        app.scrollBesideTheWheel(to: app.buttons[AccessibilityID.AccountSetup.link])
        app.buttons[AccessibilityID.AccountSetup.link].tap()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears())
        capture(app, "07-link-account")

        let taken = launch(UILaunch.Scenario.needsAccount)
        XCTAssertTrue(taken.staticTexts[AccessibilityID.AccountSetup.usernameAvailable].appears())
        taken.textFields[AccessibilityID.AccountSetup.usernameField].clearAndTypeText("taken\n")
        XCTAssertTrue(taken.buttons[AccessibilityID.AccountSetup.alternative].appears())
        capture(taken, "07a-username-taken")
        taken.buttons[AccessibilityID.AccountSetup.alternative].tap()
        let create = taken.buttons[AccessibilityID.Form.submit]
        taken.scrollBesideTheWheel(to: create)
        create.tap()
        XCTAssertTrue(taken.staticTexts[AccessibilityID.Form.error].appears())
        capture(taken, "07b-what-is-missing")

        let onboarding = launch(UILaunch.Scenario.onboarding)
        XCTAssertTrue(onboarding.staticTexts[AccessibilityID.Onboarding.title].appears())
        capture(onboarding, "08-birthday")
    }
}
