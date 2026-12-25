import XCTest

final class SettingsAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSettingsPassesTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSettings()
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testSettingsPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.waitForHome()
        app.openSettings()
        try audit(app)
    }
}
