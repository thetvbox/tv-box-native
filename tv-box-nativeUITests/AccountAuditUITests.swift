import XCTest

/// Runs Apple's accessibility audit on account setup and onboarding.
final class AccountAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAccountChoicePassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testAccountChoicePassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount, extraArguments: UILaunch.darkModeArguments)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testAccountChoicePassesTheAuditAtTheLargestTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount, extraArguments: UILaunch.largestTextArguments)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.choiceTitle].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testCreateAccountPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount)
        app.buttons[AccessibilityID.AccountSetup.create].tapWhenReady()
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testOnboardingPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.onboarding)
        XCTAssertTrue(app.textFields[AccessibilityID.Onboarding.firstName].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testOnboardingPassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.onboarding, extraArguments: UILaunch.darkModeArguments)
        XCTAssertTrue(app.textFields[AccessibilityID.Onboarding.firstName].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }
}
