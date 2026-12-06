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
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameAvailable].appears(timeout: UITimeout.element))
        // An available username is all a new account needs.
        app.buttons[AccessibilityID.AccountSetup.createSubmit].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Onboarding.title].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testACreateThatFailsSaysWhyAndCanBeTriedAgain() {
        app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount, extraArguments: [UILaunch.failArgument, "createAccount(username:)"])
        app.buttons[AccessibilityID.AccountSetup.create].tapWhenReady()
        app.textFields[AccessibilityID.AccountSetup.usernameField].tapAndType(newUsername)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameAvailable].appears(timeout: UITimeout.element))

        app.buttons[AccessibilityID.AccountSetup.createSubmit].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.AccountSetup.createSubmit].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Onboarding.title].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testATakenUsernameCannotBeCreated() {
        app.buttons[AccessibilityID.AccountSetup.create].tapWhenReady()
        app.textFields[AccessibilityID.AccountSetup.usernameField].tapAndType(takenUsername)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameTaken].appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.AccountSetup.createSubmit].isEnabled)
    }

    @MainActor
    func testLinkingAnExistingAccountSignsIn() {
        linkExistingAccount(code: UILaunch.validCode)
        app.waitForHome()
    }

    @MainActor
    func testAWrongLinkCodeShowsAnError() {
        linkExistingAccount(code: UILaunch.wrongCode)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))

        app.buttons[AccessibilityID.Form.resendCode].tap()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Form.changeEmail].tap()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears(timeout: UITimeout.element))
    }
}
