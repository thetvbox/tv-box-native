import XCTest

/// Runs Apple's accessibility audit on Settings.
final class SettingsAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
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
}
