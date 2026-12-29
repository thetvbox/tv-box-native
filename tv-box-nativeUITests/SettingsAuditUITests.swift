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
        // Its rows wrap whole, as the largest text size below shows; the audit calls a second line beside an icon clipped.
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testSettingsPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkLargestArguments)
        app.waitForHome()
        app.openSettings()
        try audit(app)
    }
}
