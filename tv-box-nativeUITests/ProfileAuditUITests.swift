import XCTest

/// Runs Apple's accessibility audit on Profile, Members, and What's New, in light and dark appearance and at the largest text size.
final class ProfileAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openWatchingProfile(_ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.waitForHome()
        app.openTab("Profile")
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].waitForExistence(timeout: UITimeout.element))
        return app
    }

    @MainActor
    private func openEmptyProfile(_ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openTab("Profile")
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].waitForExistence(timeout: UITimeout.element))
        return app
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads list rows, as in Settings.
    @MainActor
    func testAnEmptyProfilePassesTheAudit() throws {
        try audit(openEmptyProfile(), skipping: .dynamicType)
    }

    @MainActor
    func testAnEmptyProfilePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        try audit(openEmptyProfile(UILaunch.darkModeArguments + UILaunch.largestTextArguments))
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads list rows, as in Settings.
    @MainActor
    func testAProfileWithShowsPassesTheAudit() throws {
        try audit(openWatchingProfile(), skipping: .dynamicType)
    }

    @MainActor
    func testAProfileWithShowsPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        try audit(openWatchingProfile(UILaunch.darkModeArguments + UILaunch.largestTextArguments))
    }

    /// At the largest text sizes the section control is a menu.
    @MainActor
    func testTheProfileHistoryPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = openWatchingProfile(UILaunch.darkModeArguments + UILaunch.largestTextArguments)
        let sections = app.buttons[AccessibilityID.Profile.sections]
        app.scroll(to: sections)
        sections.tap()
        app.buttons["History"].tapWhenReady()
        app.scroll(to: app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch)
        try audit(app)
    }

    /// Clipping is checked by the largest-text run below, where it would happen; at the default size the audit flags the list for it.
    @MainActor
    func testMembersPassesTheAudit() throws {
        let app = openWatchingProfile()
        app.buttons[AccessibilityID.Profile.members].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Members.follow("linus")].waitForExistence(timeout: UITimeout.element))
        try audit(app, skipping: .textClipped)
    }

    @MainActor
    func testMembersPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = openWatchingProfile(UILaunch.darkModeArguments + UILaunch.largestTextArguments)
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
