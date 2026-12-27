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
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testAnEmptyFeedPassesTheAudit() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.ready)
        app.buttons["Following"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "See What Friends Watch").appears(timeout: UITimeout.element))
        // The system's ContentUnavailableView scales its own text, which the audit misreads at the default size.
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testTrendingPassesTheAudit() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.requests])
        app.buttons["Trending"].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.Activity.popular).appears(timeout: UITimeout.element))
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testTrendingPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkLargestArguments)
        app.buttons["Trending"].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.Activity.popular).appears(timeout: UITimeout.element))
        try audit(app, skipping: .textClipped)
    }
}
