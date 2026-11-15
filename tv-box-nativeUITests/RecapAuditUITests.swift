import XCTest

final class RecapAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testEveryPagePassesTheAudit() throws {
        try auditPages(of: UILaunch.recap(), every: 1, skipping: .dynamicType)
    }

    @MainActor
    func testThePagesPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.recap(extraArguments: UILaunch.darkModeArguments + UILaunch.largestTextArguments)
        try auditPages(of: app, every: 2, skipping: .textClipped)
    }

    @MainActor
    private func auditPages(of app: XCUIApplication, every swipes: Int, skipping skipped: XCUIAccessibilityAuditType = []) throws {
        try audit(app, skipping: skipped)
        let startOver = app.buttons[AccessibilityID.Recap.startOver]
        for swipe in 1...UITimeout.swipes * 2 where !startOver.isHittable {
            app.swipeUp()
            if swipe.isMultiple(of: swipes) || startOver.isHittable { try audit(app, skipping: skipped) }
        }
        XCTAssertTrue(startOver.isHittable)
    }
}
