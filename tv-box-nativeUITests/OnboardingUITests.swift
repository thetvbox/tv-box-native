import XCTest

final class OnboardingUITests: XCTestCase {
    private let birthdayYear = "1990"
    private let yearWheelIndex = 2
    private var app: XCUIApplication!

    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        app = UILaunch.app(scenario: UILaunch.Scenario.onboarding)
    }

    @MainActor
    private var advance: XCUIElement { app.buttons[AccessibilityID.Onboarding.advance] }

    @MainActor
    private func completeTheNameStep() {
        app.textFields[AccessibilityID.Onboarding.firstName].tapAndType("Ada")
        app.textFields[AccessibilityID.Onboarding.lastName].tapAndType("Lovelace")
        advance.tapWhenReady()
    }

    @MainActor
    private func completeTheBirthdayStep() {
        let picker = app.datePickers[AccessibilityID.Onboarding.birthdayPicker]
        XCTAssertTrue(picker.appears(timeout: UITimeout.element))
        XCTAssertFalse(advance.isEnabled)

        app.pickerWheels.element(boundBy: yearWheelIndex).adjust(toPickerWheelValue: birthdayYear)
        XCTAssertTrue(advance.isEnabled)
        // iOS 18's wheel keeps turning a moment after it reports the year, and a tap then is lost, so it waits for the wheel.
        app.waitForStillness()
        advance.tap()
    }

    @MainActor
    func testSigningOutFromOnboardingReturnsToSignIn() {
        app.chooseFromOverflowMenu("Sign Out")

        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testContinueStaysDisabledUntilBothNamesAreEntered() {
        XCTAssertTrue(app.staticTexts[AccessibilityID.Onboarding.title].appears(timeout: UITimeout.element))
        XCTAssertFalse(advance.isEnabled)

        app.textFields[AccessibilityID.Onboarding.firstName].tapAndType("Ada")
        XCTAssertFalse(advance.isEnabled)

        app.textFields[AccessibilityID.Onboarding.lastName].tapAndType("Lovelace")
        XCTAssertTrue(advance.isEnabled)
    }

    @MainActor
    func testTheNameStepLeadsToTheBirthdayStepWhichNeedsADate() {
        completeTheNameStep()
        XCTAssertTrue(app.datePickers[AccessibilityID.Onboarding.birthdayPicker].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Onboarding.back].exists)
        XCTAssertFalse(advance.isEnabled)
    }

    @MainActor
    func testANameThatFailsToSaveSaysWhyAndSavesOnTheNextTry() {
        let saveName = "saveName(userID:firstName:lastName:)"
        app = UILaunch.app(scenario: UILaunch.Scenario.onboarding, extraArguments: [UILaunch.failArgument, saveName])
        completeTheNameStep()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))

        advance.tap()

        XCTAssertTrue(app.datePickers[AccessibilityID.Onboarding.birthdayPicker].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testSkippingTheOptionalDisplayNameFinishesOnboarding() {
        completeTheNameStep()
        completeTheBirthdayStep()

        // The keyboard rises as the step opens and lifts Skip with it, so the tap waits for it to settle.
        app.waitForStillness()
        app.buttons[AccessibilityID.Onboarding.skip].tapWhenReady()
        app.waitForHome(of: "Ada")
    }

    @MainActor
    func testEnteringADisplayNameFinishesOnboarding() {
        let displayName = "Countess"
        completeTheNameStep()
        completeTheBirthdayStep()

        app.textFields[AccessibilityID.Onboarding.displayName].tapAndType(displayName)
        advance.tap()
        app.waitForHome(of: displayName)
    }
}
