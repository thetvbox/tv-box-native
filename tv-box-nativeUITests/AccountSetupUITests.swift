import XCTest

/// The one setup screen a new sign-in gets, and connecting an existing account from it.
final class AccountSetupUITests: XCTestCase {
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
    func testAUsernameIsFilledInSoOnlyABirthdayIsLeftToGive() {
        let app = launch([UILaunch.failArgument, Fault.createAccount])
        let create = app.buttons[AccessibilityID.Form.submit], error = app.staticTexts[AccessibilityID.Form.error]
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameAvailable].appears(timeout: UITimeout.element))
        XCTAssertEqual(app.textFields[AccessibilityID.AccountSetup.usernameField].value as? String, "jordan")
        XCTAssertFalse(app.keyboards.firstMatch.exists)

        create.tapWhenReady()
        XCTAssertTrue(error.appears(timeout: UITimeout.element))
        XCTAssertTrue(error.label.contains("birthday"))
        app.pickAnAdultBirthday()
        XCTAssertFalse(error.exists)
        create.tap()
        XCTAssertTrue(error.appears(timeout: UITimeout.element))
        create.tap()

        app.skipFirstPicks()
        app.waitForHome(of: "Jordan")
    }

    @MainActor
    func testATakenUsernameOffersAFreeOneAndCancelGoesBackToSignIn() {
        let app = launch()
        let username = app.textFields[AccessibilityID.AccountSetup.usernameField]
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameAvailable].appears(timeout: UITimeout.element))
        username.clearAndTypeText(takenUsername)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameTaken].appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.AccountSetup.alternative].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameAvailable].appears(timeout: UITimeout.element))
        XCTAssertTrue((username.value as? String)?.hasPrefix(takenUsername) == true)
        XCTAssertNotEqual(username.value as? String, takenUsername)
        let note = app.anyElement(AccessibilityID.AccountSetup.signedInAs)
        app.typeText("\n")
        app.scrollBesideTheWheel(to: note)
        XCTAssertTrue(note.label.contains("signed in with Apple"))

        app.buttons[AccessibilityID.AccountSetup.cancel].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAnExistingAccountIsLinkedOnceItsCodeIsRight() {
        let app = launch()
        let email = app.textFields[AccessibilityID.Form.emailField], code = app.textFields[AccessibilityID.Form.codeField]
        let link = app.buttons[AccessibilityID.AccountSetup.link], error = app.staticTexts[AccessibilityID.Form.error]
        app.scrollBesideTheWheel(to: link)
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

        app.scrollBesideTheWheel(to: link)
        link.tap()
        XCTAssertTrue(email.appears(timeout: UITimeout.element))
        email.clearAndTypeText(oldEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        code.tapAndType(UILaunch.validCode)
        app.waitForHome()
    }
}
