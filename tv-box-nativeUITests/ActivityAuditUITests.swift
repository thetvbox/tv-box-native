import XCTest

final class ActivityAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testActivityPassesTheAudit() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching)
        XCTAssertTrue(app.element(containing: "Grace Hopper rated Slow Horses").appears(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testTheFeedPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.activity(
            scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.friends] + UILaunch.darkLargestArguments
        )
        // Audited where it opens, as iOS 26 flags text half scrolled past the screen's edge as clipped.
        XCTAssertTrue(app.buttons[AccessibilityID.Choice.person("Ada Lovelace")].appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testAnEmptyFeedPassesTheAudit() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.ready)
        XCTAssertTrue(app.element(containing: "See What Friends Watch").appears(timeout: UITimeout.element))
        // The system's ContentUnavailableView scales its own text, which the audit misreads at the default size.
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testFollowRequestsOverTheFeedPassTheAudit() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.requests])
        XCTAssertTrue(app.buttons[AccessibilityID.Members.requests].appears(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
    }
}
