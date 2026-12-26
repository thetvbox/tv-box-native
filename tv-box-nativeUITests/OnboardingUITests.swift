import XCTest

final class OnboardingUITests: XCTestCase {
    private let birthdayYear = "1990"
    private let yearWheelIndex = 2

    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        UILaunch.app(scenario: UILaunch.Scenario.onboarding, extraArguments: arguments)
    }

    /// Fills in both names, which Continue waits for.
    @MainActor
    private func completeTheNameStep(in app: XCUIApplication) {
        let advance = app.buttons[AccessibilityID.Onboarding.advance]
        XCTAssertTrue(app.staticTexts[AccessibilityID.Onboarding.title].appears(timeout: UITimeout.element))
        XCTAssertFalse(advance.isEnabled)
        app.textFields[AccessibilityID.Onboarding.firstName].tapAndType("Ada")
        XCTAssertFalse(advance.isEnabled)
        app.textFields[AccessibilityID.Onboarding.lastName].tapAndType("Lovelace")
        advance.tapWhenReady()
    }

    @MainActor
    private func completeTheBirthdayStep(in app: XCUIApplication) {
        let advance = app.buttons[AccessibilityID.Onboarding.advance]
        XCTAssertTrue(app.datePickers[AccessibilityID.Onboarding.birthdayPicker].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Onboarding.back].exists)
        XCTAssertFalse(advance.isEnabled)

        app.pickerWheels.element(boundBy: yearWheelIndex).adjust(toPickerWheelValue: birthdayYear)
        XCTAssertTrue(advance.isEnabled)
        // iOS 18's wheel keeps turning a moment after it reports the year, and a tap then is lost, so it waits for the wheel.
        app.waitForStillness()
        advance.tap()
    }

    @MainActor
    func testSigningOutFromOnboardingReturnsToSignIn() {
        let app = launch()
        app.chooseFromOverflowMenu("Sign Out")

        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testANameThatFailsToSaveSavesOnTheNextTryAndTheDisplayNameCanBeSkipped() {
        let app = launch([UILaunch.failArgument, Fault.saveName])
        completeTheNameStep(in: app)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Onboarding.advance].tap()
        completeTheBirthdayStep(in: app)

        // The keyboard rises as the step opens and lifts Skip with it, so the tap waits for it to settle.
        app.waitForStillness()
        app.buttons[AccessibilityID.Onboarding.skip].tapWhenReady()
        app.waitForHome(of: "Ada")
    }

    @MainActor
    func testEnteringADisplayNameFinishesOnboarding() {
        let displayName = "Countess"
        let app = launch()
        completeTheNameStep(in: app)
        completeTheBirthdayStep(in: app)

        app.textFields[AccessibilityID.Onboarding.displayName].tapAndType(displayName)
        app.buttons[AccessibilityID.Onboarding.advance].tap()
        app.waitForHome(of: displayName)
    }
}
