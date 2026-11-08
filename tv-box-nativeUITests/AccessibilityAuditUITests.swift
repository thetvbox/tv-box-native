import XCTest

/// Runs Apple's accessibility audit on every screen, in light and dark appearance and at the largest text size.
final class AccessibilityAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Every audit type except element detection.
    private static let auditedTypes = XCUIAccessibilityAuditType.all.subtracting(.elementDetection)

    /// Exempt from contrast: disabled controls and text under the glass tab bar (named or not); from clipping: UIKit's search field.
    @MainActor
    private static func isExempt(_ issue: XCUIAccessibilityAuditIssue, tabBar: CGRect) -> Bool {
        if issue.auditType == .contrast {
            guard let element = issue.element else { return !tabBar.isEmpty }
            if !element.isEnabled { return true }
            if !tabBar.isEmpty, element.frame.maxY > tabBar.minY { return true }
        }
        return issue.auditType == .textClipped && issue.element?.elementType == .searchField
    }

    /// Reports each issue with the element it concerns, so a failing run says what to fix.
    @MainActor
    private func audit(_ app: XCUIApplication, skipping skipped: XCUIAccessibilityAuditType = []) throws {
        continueAfterFailure = true
        let bar = app.tabBars.firstMatch
        let tabBar = bar.exists && bar.isHittable ? bar.frame : .zero
        try app.performAccessibilityAudit(for: Self.auditedTypes.subtracting(skipped)) { issue in
            if Self.isExempt(issue, tabBar: tabBar) { return true }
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
        app.waitForHome()
        try audit(app)
    }

    @MainActor
    func testSignedInHomePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.ready,
            extraArguments: UILaunch.darkModeArguments + UILaunch.largestTextArguments
        )
        app.waitForHome()
        try audit(app)
    }

    @MainActor
    func testProfilePassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openTab("Profile")
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.settings].waitForExistence(timeout: UITimeout.navigation))
        try audit(app)
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads the rows of a scrolled sheet.
    @MainActor
    func testSettingsPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testSettingsPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openSettings()
        try audit(app)
    }

    @MainActor
    func testSearchPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        try audit(app)
    }

    @MainActor
    func testSearchResultsPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("bear\n")
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: UITimeout.navigation))
        try audit(app)
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads the rows of the list.
    @MainActor
    func testShowDetailPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testShowDetailPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openShow()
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

    @MainActor
    func testNotificationsPassTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.buttons[AccessibilityID.Notifications.bell].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Notifications"].waitForExistence(timeout: UITimeout.navigation))
        try audit(app)
    }
}
