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
    private func openEmail() {
        app.buttons[AccessibilityID.SignIn.email].tapWhenReady()
    }

    @MainActor
    func testSignInOffersAppleAPasskeyThatSaysWhyItFailedAndEmail() {
        app.buttons[AccessibilityID.SignIn.passkey].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.email].exists)
        openEmail()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.buttons[AccessibilityID.Form.emailSubmit].exists)
    }

    @MainActor
    func testNextStaysDisabledUntilTheEmailIsValid() {
        openEmail()
        let email = app.textFields[AccessibilityID.Form.emailField]
        let submit = app.buttons[AccessibilityID.Form.emailSubmit]
        XCTAssertTrue(email.appears(timeout: UITimeout.element))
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
        XCTAssertTrue(policy.appears(timeout: UITimeout.navigation))

        policy.buttons["Close"].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testACorrectEmailCodeLeadsToAccountSetup() {
        openEmail()
        app.textFields[AccessibilityID.Form.emailField].tapAndType(validEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        app.textFields[AccessibilityID.Form.codeField].tapAndType(UILaunch.validCode)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAWrongEmailCodeShowsAnErrorUntilANewCodeOrEmailIsAskedFor() {
        openEmail()
        app.textFields[AccessibilityID.Form.emailField].tapAndType(validEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        app.textFields[AccessibilityID.Form.codeField].tapAndType(UILaunch.wrongCode)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))

        app.buttons["Resend Code"].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].disappears(timeout: UITimeout.element))
        app.buttons["Use a Different Email"].tapWhenReady()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAPastedCodeWithSpacesIsAccepted() {
        openEmail()
        app.textFields[AccessibilityID.Form.emailField].tapAndType(validEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        app.textFields[AccessibilityID.Form.codeField].tapAndType("123 456")
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].appears(timeout: UITimeout.element))
    }
}
