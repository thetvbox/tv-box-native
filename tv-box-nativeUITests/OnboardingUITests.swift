import XCTest

/// The birthday an older account is asked for.
final class OnboardingUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        UILaunch.app(scenario: UILaunch.Scenario.onboarding, extraArguments: arguments)
    }

    @MainActor
    func testSigningOutFromOnboardingReturnsToSignIn() {
        let app = launch()
        app.chooseFromOverflowMenu("Sign Out")

        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testABirthdayIsAskedForAndSavesOnTheNextTryWhenItFails() {
        let app = launch([UILaunch.failArgument, Fault.saveBirthday])
        let submit = app.buttons[AccessibilityID.Form.submit], error = app.staticTexts[AccessibilityID.Form.error]
        XCTAssertTrue(app.staticTexts[AccessibilityID.Onboarding.title].appears(timeout: UITimeout.element))
        submit.tapWhenReady()
        XCTAssertTrue(error.appears(timeout: UITimeout.element))
        app.pickAnAdultBirthday()
        XCTAssertFalse(error.exists)
        submit.tap()
        XCTAssertTrue(error.appears(timeout: UITimeout.element))
        submit.tap()
        app.waitForHome(of: "jordan")
    }
}
