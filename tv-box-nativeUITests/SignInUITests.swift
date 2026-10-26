import XCTest

final class SignInUITests: XCTestCase {
    private let validEmail = "a@b.co"
    private var app: XCUIApplication!

    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        app = UILaunch.app(scenario: UILaunch.Scenario.signedOut)
    }

    @MainActor
    func testSignInOffersPasskeyAndEmail() {
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].exists)
        XCTAssertTrue(app.buttons[AccessibilityID.Form.emailSubmit].exists)
    }

    @MainActor
    func testContinueStaysDisabledUntilTheEmailIsValid() {
        let email = app.textFields[AccessibilityID.Form.emailField]
        let submit = app.buttons[AccessibilityID.Form.emailSubmit]
        XCTAssertTrue(email.waitForExistence(timeout: UITimeout.element))
        XCTAssertFalse(submit.isEnabled)

        email.tapAndType("not-an-email")
        XCTAssertFalse(submit.isEnabled)

        email.clearAndTypeText(validEmail)
        XCTAssertTrue(submit.isEnabled)
    }

    @MainActor
    func testPrivacyPolicyOpensAndCloses() {
        app.buttons[AccessibilityID.SignIn.privacyPolicy].tapWhenReady()
        let policy = app.navigationBars["Privacy Policy"]
        XCTAssertTrue(policy.waitForExistence(timeout: UITimeout.navigation))

        policy.buttons["Close"].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.navigation))
    }

    @MainActor
    func testACorrectEmailCodeLeadsToAccountSetup() {
        app.textFields[AccessibilityID.Form.emailField].tapAndType(validEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        app.textFields[AccessibilityID.Form.codeField].tapAndType(UILaunch.validCode)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testAWrongEmailCodeShowsAnError() {
        app.textFields[AccessibilityID.Form.emailField].tapAndType(validEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        app.textFields[AccessibilityID.Form.codeField].tapAndType(UILaunch.wrongCode)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testAPastedCodeWithSpacesIsAccepted() {
        app.textFields[AccessibilityID.Form.emailField].tapAndType(validEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        app.textFields[AccessibilityID.Form.codeField].tapAndType("123 456")
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].waitForExistence(timeout: UITimeout.element))
    }
}
