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
    func testEveryonePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkLargestArguments)
        app.buttons["Everyone"].tapWhenReady()
        // Audited where it opens, as iOS 26 flags text half scrolled past the screen's edge as clipped.
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testAnEmptyFeedPassesTheAudit() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.ready)
        XCTAssertTrue(app.element(containing: "No Activity Yet").appears(timeout: UITimeout.element))
        try audit(app)
    }
}
