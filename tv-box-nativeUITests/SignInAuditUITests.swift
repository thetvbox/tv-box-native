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
        let app = openLegal(LegalLink.privacy, titled: "Privacy Policy")
        try audit(app)
    }

    @MainActor
    func testTermsOfUsePassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = openLegal(LegalLink.terms, titled: "Terms of Use", extraArguments: arguments)
        try audit(app)
    }

    /// Opens a legal page from the sign-in agreement, or from Settings on iOS 18, whose inline links UI tests can't see.
    @MainActor
    private func openLegal(_ link: String, titled title: String, extraArguments: [String] = []) -> XCUIApplication {
        let app: XCUIApplication
        if #available(iOS 26, *) {
            app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: extraArguments)
            app.links[link].tapWhenReady()
        } else {
            app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: extraArguments)
            app.waitForHome()
            app.openSettings()
            let row = app.buttons[title]
            app.scroll(to: row)
            row.tap()
        }
        XCTAssertTrue(app.navigationBars[title].appears(timeout: UITimeout.navigation))
        return app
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
