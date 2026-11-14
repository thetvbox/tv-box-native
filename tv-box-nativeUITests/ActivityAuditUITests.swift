import XCTest

/// Runs Apple's accessibility audit on Activity, for the people you follow and for everyone, in light and dark at the largest text size.
final class ActivityAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads list rows, as in Settings.
    @MainActor
    func testActivityPassesTheAudit() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching)
        XCTAssertTrue(app.element(containing: "Grace Hopper rated Slow Horses").waitForExistence(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testEveryonePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.buttons[AccessibilityID.Activity.scope].tapWhenReady()
        app.buttons["Everyone"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    /// Someone who follows nobody starts on Everyone; an empty group shows why there is nothing yet.
    @MainActor
    func testAnEmptyFeedPassesTheAudit() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.ready)
        XCTAssertTrue(app.element(containing: "No Activity Yet").waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }
}
