import XCTest

final class AccountSetupUITests: XCTestCase {
    private let newUsername = "new_user"
    private let takenUsername = "taken"
    private let oldEmail = "old@example.com"
    private var app: XCUIApplication!

    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount)
    }

    @MainActor
    private func linkExistingAccount(code: String) {
        app.buttons[AccessibilityID.AccountSetup.link].tapWhenReady()
        app.textFields[AccessibilityID.Form.emailField].tapAndType(oldEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        app.textFields[AccessibilityID.Form.codeField].tapAndType(code)
    }

    @MainActor
    func testCreatingAnAccountContinuesToOnboarding() {
        app.buttons[AccessibilityID.AccountSetup.create].tapWhenReady()
        app.textFields[AccessibilityID.AccountSetup.usernameField].tapAndType(newUsername)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameAvailable].waitForExistence(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.AccountSetup.createSubmit].isEnabled)
        app.textFields[AccessibilityID.AccountSetup.inviteField].tapAndType(UILaunch.inviteCode)

        app.buttons[AccessibilityID.AccountSetup.createSubmit].tap()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Onboarding.title].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testATakenUsernameCannotBeCreated() {
        app.buttons[AccessibilityID.AccountSetup.create].tapWhenReady()
        app.textFields[AccessibilityID.AccountSetup.usernameField].tapAndType(takenUsername)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameTaken].waitForExistence(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.AccountSetup.createSubmit].isEnabled)
    }

    @MainActor
    func testLinkingAnExistingAccountSignsIn() {
        linkExistingAccount(code: UILaunch.validCode)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Home.welcome].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testAWrongLinkCodeShowsAnError() {
        linkExistingAccount(code: UILaunch.wrongCode)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].waitForExistence(timeout: UITimeout.element))
    }
}
