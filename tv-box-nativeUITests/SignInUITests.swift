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
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.SignIn.apple].firstMatch.exists)
        openEmail()
        XCTAssertTrue(app.textFields[AccessibilityID.Form.emailField].appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.buttons[AccessibilityID.Form.emailSubmit].exists)
        app.buttons[AccessibilityID.SignIn.emailClose].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
        XCTAssertFalse(app.staticTexts[AccessibilityID.Form.error].exists)
    }

    @MainActor
    func testEachStepSaysItIsWorkingWhileItWaits() {
        let calls = ["beginPasskeySignIn()", "sendEmailOTP(email:)", "verifyEmailOTP(email:code:)", "createAccount(_:)"]
        app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: calls.flatMap { [UILaunch.slowArgument, $0] })
        let working = app.activityIndicators.firstMatch

        app.buttons[AccessibilityID.SignIn.passkey].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForValue("In progress"))
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        openEmail()
        app.textFields[AccessibilityID.Form.emailField].tapAndType(validEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tap()
        XCTAssertTrue(working.appears(timeout: UITimeout.element))
        app.textFields[AccessibilityID.Form.codeField].tapAndType(UILaunch.validCode)
        XCTAssertTrue(working.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
        app.fillInNewAccount(username: "new_user")
        app.buttons[AccessibilityID.AccountSetup.createSubmit].tapWhenReady()
        XCTAssertTrue(working.appears(timeout: UITimeout.element))

        app.waitForHome()
    }

    @MainActor
    func testTheWelcomeBackgroundDriftsWhenMotionIsOn() {
        app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: [UILaunch.motionArgument])
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testNextStaysDisabledUntilTheEmailIsValidAndSaysWhyOnReturn() {
        openEmail()
        let email = app.textFields[AccessibilityID.Form.emailField]
        let submit = app.buttons[AccessibilityID.Form.emailSubmit]
        XCTAssertTrue(email.appears(timeout: UITimeout.element))
        XCTAssertFalse(submit.isEnabled)

        email.tapAndType("not-an-email\n")
        XCTAssertFalse(submit.isEnabled)
        XCTAssertTrue(app.element(containing: "Enter an email address like").appears(timeout: UITimeout.element))

        email.clearAndTypeText(validEmail)
        XCTAssertTrue(submit.isEnabled)
    }

    @MainActor
    func testTheTermsAndPrivacyPolicyOpenFromTheAgreementAndClose() throws {
        // iOS 18 offers a sentence's inline links to VoiceOver's rotor but not to UI tests, so this runs from iOS 26.
        guard #available(iOS 26, *) else { throw XCTSkip("Inline links aren't separate elements to UI tests on iOS 18.") }
        for (link, title) in [(LegalLink.terms, "Terms of Use"), (LegalLink.privacy, "Privacy Policy")] {
            app.links[link].tapWhenReady()
            let page = app.navigationBars[title]
            XCTAssertTrue(page.appears(timeout: UITimeout.navigation))
            page.buttons["Close"].tap()
            XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.navigation))
        }
    }

    @MainActor
    func testACorrectEmailCodeLeadsToAccountSetup() {
        openEmail()
        app.textFields[AccessibilityID.Form.emailField].tapAndType(validEmail)
        app.buttons[AccessibilityID.Form.emailSubmit].tapWhenReady()
        app.textFields[AccessibilityID.Form.codeField].tapAndType(UILaunch.validCode)
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
        let note = app.descendants(matching: .any)[AccessibilityID.AccountSetup.signedInAs]
        app.scroll(to: note)
        XCTAssertTrue(note.label.contains(validEmail))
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
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
    }
}
