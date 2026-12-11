import XCTest

/// The Year in Review's pages, audited in parts so no one test runs long.
final class RecapAuditUITests: XCTestCase {
    /// The first page of each second half.
    private let middlePage = 6

    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheFirstPagesPassTheAudit() throws {
        try audit(pages: 0..<middlePage, andTheEnd: false, of: UILaunch.recap(), skipping: .dynamicType)
    }

    @MainActor
    func testTheLastPagesPassTheAudit() throws {
        try audit(pages: middlePage..<Int.max, andTheEnd: true, of: UILaunch.recap(), skipping: .dynamicType)
    }

    @MainActor
    func testTheFirstPagesPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        try audit(pages: 0..<middlePage, every: 2, andTheEnd: false, of: darkAtTheLargestTextSize(), skipping: .textClipped)
    }

    @MainActor
    func testTheLastPagesPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        try audit(pages: middlePage..<Int.max, every: 2, andTheEnd: false, of: darkAtTheLargestTextSize(), skipping: .textClipped)
    }

    /// The simulator's audit of this page now and then never returns, so it runs alone and gives up after a minute.
    @MainActor
    func testTheEndPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        executionTimeAllowance = UITimeout.stuckAudit
        try audit(pages: 0..<0, andTheEnd: true, of: darkAtTheLargestTextSize(), skipping: .textClipped)
    }

    @MainActor
    private func darkAtTheLargestTextSize() -> XCUIApplication {
        UILaunch.recap(extraArguments: UILaunch.darkModeArguments + UILaunch.largestTextArguments)
    }

    /// Swipes through the story auditing every `step`th page in `pages`, then the closing page if asked, stopping once done.
    @MainActor
    private func audit(
        pages: Range<Int>,
        every step: Int = 1,
        andTheEnd end: Bool,
        of app: XCUIApplication,
        skipping skipped: XCUIAccessibilityAuditType
    ) throws {
        let startOver = app.buttons[AccessibilityID.Recap.startOver]
        // Asking a missing element whether it's hittable makes XCTest look for it again for seconds, so check it exists first.
        let reachedTheEnd = { startOver.exists && startOver.isHittable }
        for page in 0...UITimeout.swipes * 2 {
            if page > 0 {
                // At accessibility sizes the pages scroll freely, so the audit waits for a swipe to coast to a stop.
                app.swipeUp()
                app.waitForStillness()
            }
            if reachedTheEnd() {
                if end { try audit(app, skipping: skipped) }
                return
            }
            if pages.contains(page), page.isMultiple(of: step) { try audit(app, skipping: skipped) }
            if page >= pages.upperBound - 1, !end { return }
        }
        XCTFail("The story never reached its end")
    }
}
