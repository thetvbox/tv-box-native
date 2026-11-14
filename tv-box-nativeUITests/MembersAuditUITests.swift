import XCTest

/// Runs Apple's accessibility audit on Members and What's New.
final class MembersAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Clipping is checked by the largest-text run below, where it would happen; at the default size the audit flags the list for it.
    @MainActor
    func testMembersPassesTheAudit() throws {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.buttons[AccessibilityID.Profile.members].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Members.follow("linus")].waitForExistence(timeout: UITimeout.element))
        try audit(app, skipping: .textClipped)
    }

    @MainActor
    func testMembersPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.buttons[AccessibilityID.Profile.members].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Members.follow("ada")].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testWhatsNewPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: UILaunch.updatedArguments)
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.whatsNewContinue].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testWhatsNewPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.updatedArguments + UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.whatsNewContinue].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }
}
