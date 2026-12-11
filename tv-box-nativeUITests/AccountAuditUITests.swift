import XCTest

final class AccountAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openSetup(_ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount, extraArguments: arguments)
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testCreateAccountPassesTheAudit() throws {
        try audit(openSetup())
    }

    @MainActor
    func testCreateAccountPassesTheAuditInDarkMode() throws {
        try audit(openSetup(UILaunch.darkModeArguments))
    }

    @MainActor
    func testCreateAccountPassesTheAuditAtTheLargestTextSize() throws {
        try audit(openSetup(UILaunch.largestTextArguments))
    }

    @MainActor
    func testOnboardingPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.onboarding)
        XCTAssertTrue(app.textFields[AccessibilityID.Onboarding.firstName].appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testOnboardingPassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.onboarding, extraArguments: UILaunch.darkModeArguments)
        XCTAssertTrue(app.textFields[AccessibilityID.Onboarding.firstName].appears(timeout: UITimeout.element))
        try audit(app)
    }
}
