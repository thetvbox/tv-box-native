import XCTest

/// What someone sees before they have an account, in the audit.
final class LookingAroundAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func auditHomeAndTheSheet(_ extraArguments: [String]) throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.browsing, extraArguments: extraArguments)
        let start = app.buttons[AccessibilityID.Home.startShow(ShowID.severance)]
        XCTAssertTrue(start.appears(timeout: UITimeout.element))
        // The posters' names keep room for each other in a row, so they shrink a little before they wrap.
        try audit(app, skipping: .dynamicType)
        app.scroll(clearOfTabBar: start)
        start.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Visitor.close].appears(timeout: UITimeout.element))
        // A sheet at less than its full height draws a little smaller, which the audit reads as clipped.
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testHomeAndTheSignInSheetPassTheAudit() throws {
        try auditHomeAndTheSheet([])
    }

    @MainActor
    func testHomeAndTheSignInSheetPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        try auditHomeAndTheSheet(UILaunch.darkLargestArguments)
    }

    @MainActor
    func testActivityAndProfilePassTheAudit() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.browsing)
        for tab in ["Activity", "Profile"] {
            app.openTab(tab)
            XCTAssertTrue(app.buttons[AccessibilityID.Visitor.signIn].appears(timeout: UITimeout.element))
            // The system's own empty page keeps its heading to one size step.
            try audit(app, skipping: .textClipped)
        }
    }
}
