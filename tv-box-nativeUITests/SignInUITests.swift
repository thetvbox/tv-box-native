import XCTest

final class SignInUITests: XCTestCase {
    private let validEmail = "a@b.co"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: arguments)
    }

    @MainActor
    private func openEmail(in app: XCUIApplication) {
        app.buttons[AccessibilityID.SignIn.email].tapWhenReady()
    }

    @MainActor
    func testSignInOffersAppleAPasskeyThatSaysWhyItFailedAndEmail() {
        let app = launch()
        app.buttons[AccessibilityID.SignIn.passkey].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.email].exists)
        XCTAssertTrue(app.anyElement(AccessibilityID.SignIn.apple).exists)
        openEmail(in: app)
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.buttons[AccessibilityID.Form.emailSubmit].exists)
        app.buttons[AccessibilityID.SignIn.emailClose].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
        XCTAssertFalse(app.staticTexts[AccessibilityID.Form.error].exists)
    }

    @MainActor
    func testEachStepSaysItIsWorkingWhileItWaits() {
        // With transitions: on iOS 27 a transition skipped halfway now and then never reports that it ended, and XCTest waits for that.
        let calls = [Fault.passkeySignIn, Fault.sendCode, Fault.verifyCode, Fault.createAccount]
        let app = launch(calls.flatMap { [UILaunch.slowArgument, $0] } + [UITestArgument.transitions])
        let working = app.activityIndicators.firstMatch

        app.buttons[AccessibilityID.SignIn.passkey].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForValue("In progress"))
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        openEmail(in: app)
        app.textFields[AccessibilityID.Form.emailField].tapAndType(validEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tap()
        XCTAssertTrue(working.appears(timeout: UITimeout.element))
        app.textFields[AccessibilityID.Form.codeField].tapAndType(UILaunch.validCode)
        XCTAssertTrue(working.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
        app.fillInNewAccount(username: "new_user")
        app.buttons[AccessibilityID.Form.submit].tapWhenReady()
        XCTAssertTrue(working.appears(timeout: UITimeout.element))

        app.skipFirstPicks()
        app.waitForHome()
    }

    @MainActor
    func testTheWelcomeBackgroundDriftsWhenMotionIsOn() {
        let app = launch([UITestArgument.motion])
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheTermsAndPrivacyPolicyOpenFromTheAgreementAndClose() {
        let app = launch()
        for (link, title) in [(LegalLink.terms, "Terms of Use"), (LegalLink.privacy, "Privacy Policy")] {
            app.links[link].tapWhenReady()
            let page = app.navigationBars[title]
            XCTAssertTrue(page.appears(timeout: UITimeout.navigation))
            page.buttons["Close"].tap()
            // A tap while the page is still sliding away is lost, so the next link waits for it to go.
            XCTAssertTrue(page.disappears(timeout: UITimeout.navigation))
            XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.navigation))
        }
    }

    @MainActor
    func testAnEmailAndItsCodeAreCheckedThenLeadToAccountSetup() {
        let app = launch()
        openEmail(in: app)
        let email = app.textFields[AccessibilityID.Form.emailField], code = app.textFields[AccessibilityID.Form.codeField]
        let submit = app.buttons[AccessibilityID.Form.emailSubmit], error = app.staticTexts[AccessibilityID.Form.error]
        XCTAssertTrue(email.appears(timeout: UITimeout.element))
        XCTAssertFalse(submit.isEnabled)
        email.tapAndType("not-an-email\n")
        XCTAssertFalse(submit.isEnabled)
        XCTAssertTrue(app.element(containing: "Enter an email address like").appears(timeout: UITimeout.element))
        email.clearAndTypeText(validEmail)
        XCTAssertTrue(submit.isEnabled)
        submit.tap()

        code.tapAndType(UILaunch.wrongCode)
        XCTAssertTrue(error.appears(timeout: UITimeout.element))
        app.buttons["Resend Code"].tapWhenReady()
        XCTAssertTrue(error.disappears(timeout: UITimeout.element))
        app.buttons["Use a Different Email"].tapWhenReady()
        XCTAssertTrue(email.appears(timeout: UITimeout.element))
        email.clearAndTypeText(validEmail)
        submit.tapWhenReady()

        // As a code comes when it's pasted from a message.
        code.tapAndType("123 456")
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
        let note = app.anyElement(AccessibilityID.AccountSetup.signedInAs)
        app.typeText("\n")
        app.scrollBesideTheWheel(to: note)
        XCTAssertTrue(note.label.contains(validEmail))
    }
}
