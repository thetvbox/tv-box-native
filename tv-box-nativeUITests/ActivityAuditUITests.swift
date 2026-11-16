import XCTest

final class ActivityAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testActivityPassesTheAudit() throws {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching)
        XCTAssertTrue(app.element(containing: "Grace Hopper rated Slow Horses").appears(timeout: UITimeout.element))
        // The posters' monogram badges read as clippable here; the largest-text audit below checks clipping where it can happen.
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testEveryonePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.descendants(matching: .any)[AccessibilityID.Activity.scope].firstMatch.tapWhenReady()
        app.buttons["Everyone"].tapWhenReady()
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
