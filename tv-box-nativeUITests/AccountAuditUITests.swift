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
    func testWhatIsMissingPassesTheAuditAtTheLargestTextSize() throws {
        try audit(withABirthdayMissing(UILaunch.darkLargestArguments))
    }

    @MainActor
    func testWhatIsMissingPassesTheAudit() throws {
        // At the largest sizes the error joins the page, which the audit takes for text that stops growing; the test above covers it.
        try audit(withABirthdayMissing(), skipping: .dynamicType, under: XCUIApplication().staticTexts[AccessibilityID.Form.error])
    }

    @MainActor
    private func withABirthdayMissing(_ arguments: [String] = []) -> XCUIApplication {
        let app = openSetup(arguments)
        XCTAssertTrue(app.staticTexts[AccessibilityID.AccountSetup.usernameAvailable].appears(timeout: UITimeout.element))
        let create = app.buttons[AccessibilityID.Form.submit]
        app.scrollBesideTheWheel(to: create)
        create.tap()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Form.error].appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testOnboardingPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.onboarding)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Onboarding.title].appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testOnboardingPassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.onboarding, extraArguments: UILaunch.darkModeArguments)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Onboarding.title].appears(timeout: UITimeout.element))
        try audit(app)
    }
}
