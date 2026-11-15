import XCTest

final class ProfileAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAnEmptyProfilePassesTheAudit() throws {
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.ready), skipping: .dynamicType)
    }

    @MainActor
    func testAnEmptyProfilePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.ready, extraArguments: arguments))
    }

    @MainActor
    func testAProfileWithShowsPassesTheAudit() throws {
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.watching), skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testAProfileWithShowsPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: arguments))
    }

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
