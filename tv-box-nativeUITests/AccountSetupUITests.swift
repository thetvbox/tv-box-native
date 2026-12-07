import XCTest

/// The one setup screen a new sign-in gets, and connecting an existing account from it.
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
    private var create: XCUIElement { app.buttons[AccessibilityID.AccountSetup.createSubmit] }

    @MainActor
    private func linkExistingAccount(code: String) {
        app.scroll(to: app.buttons[AccessibilityID.AccountSetup.link])
        app.buttons[AccessibilityID.AccountSetup.link].tap()
        app.textFields[AccessibilityID.Form.emailField].tapAndType(oldEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        app.textFields[AccessibilityID.Form.codeField].tapAndType(code)
    }

    @MainActor
    func testANewAccountNeedsEveryAnswerThenGoesStraightToHome() {
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
        XCTAssertFalse(create.isEnabled)

        app.fillInNewAccount(username: newUsername)
        app.textFields[AccessibilityID.AccountSetup.displayName].tapAndType("Ada L")
        create.tapWhenReady()

        app.waitForHome()
    }

    @MainActor
    func testACreateThatFailsSaysWhyAndCanBeTriedAgain() {
        app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount, extraArguments: [UILaunch.failArgument, "createAccount(_:)"])
        app.fillInNewAccount(username: newUsername)

        create.tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        create.tapWhenReady()
        app.waitForHome()
    }

    @MainActor
    func testATakenUsernameCannotBeCreated() {
        app.textFields[AccessibilityID.AccountSetup.usernameField].tapAndType(takenUsername)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameTaken].appears(timeout: UITimeout.element))
        XCTAssertFalse(create.isEnabled)
    }

    @MainActor
    func testCancelGoesBackToSignIn() {
        app.buttons[AccessibilityID.AccountSetup.cancel].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheFormSaysWhichSignInThisIs() {
        let note = app.descendants(matching: .any)[AccessibilityID.AccountSetup.signedInAs]
        app.scroll(to: note)
        XCTAssertTrue(note.label.contains("signed in with Apple"))
    }

    @MainActor
    func testLinkingAnExistingAccountSignsIn() {
        linkExistingAccount(code: UILaunch.validCode)
        app.waitForHome()
    }

    @MainActor
    func testAWrongLinkCodeShowsAnErrorAndBackReturnsToTheForm() {
        linkExistingAccount(code: UILaunch.wrongCode)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))

        app.buttons[AccessibilityID.Form.resendCode].tap()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Form.changeEmail].tap()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears(timeout: UITimeout.element))
        app.buttons["BackButton"].firstMatch.tap()
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
    }
}
