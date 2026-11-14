import XCTest

/// Runs Apple's accessibility audit on Profile, empty and with shows, in light and dark appearance and at the largest text size.
final class ProfileAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads list rows, as in Settings.
    @MainActor
    func testAnEmptyProfilePassesTheAudit() throws {
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.ready), skipping: .dynamicType)
    }

    @MainActor
    func testAnEmptyProfilePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.ready, extraArguments: arguments))
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads list rows, as in Settings.
    @MainActor
    func testAProfileWithShowsPassesTheAudit() throws {
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.watching), skipping: .dynamicType)
    }

    @MainActor
    func testAProfileWithShowsPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: arguments))
    }

    /// At the largest text sizes the section control is a menu.
    @MainActor
    func testTheProfileHistoryPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        let sections = app.buttons[AccessibilityID.Profile.sections]
        app.scroll(to: sections)
        sections.tap()
        app.buttons["History"].tapWhenReady()
        app.scroll(to: app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch)
        try audit(app)
    }
}
