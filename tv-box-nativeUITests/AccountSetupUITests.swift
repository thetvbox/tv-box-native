import XCTest

/// The one setup screen a new sign-in gets, and connecting an existing account from it.
final class AccountSetupUITests: XCTestCase {
    private let newUsername = "new_user"
    private let takenUsername = "taken"
    private let oldEmail = "old@example.com"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        UILaunch.app(scenario: UILaunch.Scenario.needsAccount, extraArguments: arguments)
    }

    @MainActor
    func testANewAccountNeedsEveryAnswerAndCanBeTriedAgainWhenItFails() {
        let app = launch([UILaunch.failArgument, Fault.createAccount])
        let create = app.buttons[AccessibilityID.AccountSetup.createSubmit]
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
        XCTAssertFalse(create.isEnabled)

        app.fillInNewAccount(username: newUsername)
        app.textFields[AccessibilityID.AccountSetup.displayName].tapAndType("Ada L")
        create.tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        create.tapWhenReady()

        app.waitForHome()
    }

    @MainActor
    func testATakenUsernameCannotBeCreatedAndCancelGoesBackToSignIn() {
        let app = launch()
        app.textFields[AccessibilityID.AccountSetup.usernameField].tapAndType(takenUsername)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameTaken].appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.AccountSetup.createSubmit].isEnabled)
        let note = app.anyElement(AccessibilityID.AccountSetup.signedInAs)
        app.scroll(to: note)
        XCTAssertTrue(note.label.contains("signed in with Apple"))

        app.buttons[AccessibilityID.AccountSetup.cancel].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAnExistingAccountIsLinkedOnceItsCodeIsRight() {
        let app = launch()
        let email = app.textFields[AccessibilityID.Form.emailField], code = app.textFields[AccessibilityID.Form.codeField]
        let link = app.buttons[AccessibilityID.AccountSetup.link], error = app.staticTexts[AccessibilityID.Form.error]
        app.scroll(to: link)
        link.tap()
        email.tapAndType(oldEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        code.tapAndType(UILaunch.wrongCode)
        XCTAssertTrue(error.appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Form.resendCode].tap()
        XCTAssertTrue(error.disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Form.changeEmail].tap()
        XCTAssertTrue(email.appears(timeout: UITimeout.element))
        app.goBack()
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))

        app.scroll(to: link)
        link.tap()
        XCTAssertTrue(email.appears(timeout: UITimeout.element))
        email.clearAndTypeText(oldEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        code.tapAndType(UILaunch.validCode)
        app.waitForHome()
    }
}
