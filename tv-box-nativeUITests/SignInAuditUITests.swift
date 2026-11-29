import XCTest

final class SignInAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSignInPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testSignInPassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: UILaunch.darkModeArguments)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testSignInPassesTheAuditAtTheLargestTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: UILaunch.largestTextArguments)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testPrivacyPolicyPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut)
        app.links[LegalLink.privacy].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Privacy Policy"].appears(timeout: UITimeout.navigation))
        try audit(app)
    }

    @MainActor
    func testTermsOfUsePassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: arguments)
        app.links[LegalLink.terms].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Terms of Use"].appears(timeout: UITimeout.navigation))
        try audit(app)
    }

    @MainActor
    func testTheLockScreenPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.locked)
        app.waitForLockScreen()
        try audit(app)
    }

    @MainActor
    func testTheLockScreenPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.locked, extraArguments: arguments)
        app.waitForLockScreen()
        try audit(app)
    }
}
