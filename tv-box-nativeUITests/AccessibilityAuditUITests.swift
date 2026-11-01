import XCTest

/// Runs Apple's accessibility audit on every screen, in light and dark appearance and at the largest text size.
final class AccessibilityAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Every audit type except element detection.
    private static let auditedTypes = XCUIAccessibilityAuditType.all.subtracting(.elementDetection)

    /// Disabled controls are exempt from the contrast minimum.
    @MainActor
    private static func isExempt(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        issue.auditType == .contrast && issue.element?.isEnabled == false
    }

    /// Reports each issue with the element it concerns, so a failing run says what to fix.
    @MainActor
    private func audit(_ app: XCUIApplication) throws {
        continueAfterFailure = true
        try app.performAccessibilityAudit(for: Self.auditedTypes) { issue in
            if Self.isExempt(issue) { return true }
            let element = issue.element.map {
                "\($0.elementType.rawValue) '\($0.label)' id '\($0.identifier)' frame \($0.frame)"
            } ?? "no element"
            XCTFail("\(issue.auditType.rawValue): \(issue.compactDescription) - \(issue.detailedDescription) [\(element)]")
            self.attachScreenshots(of: issue, in: app)
            return true
        }
    }

    /// Keeps a picture of the flagged element and the whole screen, so a CI failure shows what the audit measured.
    @MainActor
    private func attachScreenshots(of issue: XCUIAccessibilityAuditIssue, in app: XCUIApplication) {
        var shots = [XCTAttachment(screenshot: app.screenshot())]
        if let element = issue.element, element.exists { shots.append(XCTAttachment(screenshot: element.screenshot())) }
        for shot in shots {
            shot.lifetime = .keepAlways
            add(shot)
        }
    }

    @MainActor
    func testSignInPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testSignInPassesTheAuditInDarkMode() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: UILaunch.darkModeArguments)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testSignInPassesTheAuditAtTheLargestTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut, extraArguments: UILaunch.largestTextArguments)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testPrivacyPolicyPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.signedOut)
        app.buttons[AccessibilityID.SignIn.privacyPolicy].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Privacy Policy"].waitForExistence(timeout: UITimeout.navigation))
        try audit(app)
    }

    @MainActor
    func testAccountChoicePassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.needsAccount)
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

    @MainActor
    func testSignedInHomePassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        XCTAssertTrue(app.staticTexts[AccessibilityID.Home.welcome].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testSignedInHomePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.ready,
            extraArguments: UILaunch.darkModeArguments + UILaunch.largestTextArguments
        )
        XCTAssertTrue(app.staticTexts[AccessibilityID.Home.welcome].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }
}
