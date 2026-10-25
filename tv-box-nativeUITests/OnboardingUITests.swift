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
        XCTAssertTrue(picker.waitForExistence(timeout: UITimeout.element))
        XCTAssertFalse(advance.isEnabled)

        app.pickerWheels.element(boundBy: yearWheelIndex).adjust(toPickerWheelValue: birthdayYear)
        XCTAssertTrue(advance.isEnabled)
        advance.tap()
    }

    @MainActor
    func testContinueStaysDisabledUntilBothNamesAreEntered() {
        XCTAssertTrue(app.staticTexts[AccessibilityID.Onboarding.title].waitForExistence(timeout: UITimeout.element))
        XCTAssertFalse(advance.isEnabled)

        app.textFields[AccessibilityID.Onboarding.firstName].tapAndType("Ada")
        XCTAssertFalse(advance.isEnabled)

        app.textFields[AccessibilityID.Onboarding.lastName].tapAndType("Lovelace")
        XCTAssertTrue(advance.isEnabled)
    }

    @MainActor
    func testTheNameStepLeadsToTheBirthdayStepWhichNeedsADate() {
        completeTheNameStep()
        XCTAssertTrue(app.datePickers[AccessibilityID.Onboarding.birthdayPicker].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Onboarding.back].exists)
        XCTAssertFalse(advance.isEnabled)
    }

    @MainActor
    func testSkippingTheOptionalDisplayNameFinishesOnboarding() {
        completeTheNameStep()
        completeTheBirthdayStep()

        app.buttons[AccessibilityID.Onboarding.skip].tapWhenReady()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Home.welcome].waitForExistence(timeout: UITimeout.element))
        XCTAssertEqual(app.staticTexts[AccessibilityID.Home.welcome].label, "Welcome, Ada")
    }

    @MainActor
    func testEnteringADisplayNameFinishesOnboarding() {
        let displayName = "Countess"
        completeTheNameStep()
        completeTheBirthdayStep()

        app.textFields[AccessibilityID.Onboarding.displayName].tapAndType(displayName)
        advance.tap()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Home.welcome].waitForExistence(timeout: UITimeout.element))
        XCTAssertEqual(app.staticTexts[AccessibilityID.Home.welcome].label, "Welcome, \(displayName)")
    }
}
