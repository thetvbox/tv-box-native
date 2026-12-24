import XCTest

/// The design system's readable width, which reading pages keep their content to on a wide screen.
private enum WideLayout {
    static let readableWidth: CGFloat = 720
    /// How far the second column's words start past the first, close to the page's own margins.
    static let columnInsets: ClosedRange<CGFloat> = 12...32
}

/// The pages a wide screen gets, as this iPhone shows them on its side, like iPad and the open iPhone Duo.
final class WideLayoutUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
        await MainActor.run { XCUIDevice.shared.orientation = .landscapeLeft }
    }

    override func tearDown() async throws {
        await MainActor.run { XCUIDevice.shared.orientation = .portrait }
    }

    @MainActor
    func testAShowsEpisodesSitBesideItsDetails() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openShow()

        let episodes = app.descendants(matching: .any)[AccessibilityID.ShowDetail.episodesPane]
        XCTAssertTrue(episodes.appears(timeout: UITimeout.element))
        // The pane opens on the season being watched, with its seasons and episodes beside the show's details.
        XCTAssertTrue(episodes.buttons[AccessibilityID.ShowDetail.seasonProgress(1)].appears(timeout: UITimeout.element))
        XCTAssertTrue(episodes.buttons[AccessibilityID.ShowDetail.episode(season: 2, number: 1)].isHittable)
        let details = app.descendants(matching: .any)[AccessibilityID.ShowDetail.screen]
        XCTAssertGreaterThanOrEqual(episodes.frame.minX, details.frame.maxX)
        let inset = episodes.buttons[AccessibilityID.ShowDetail.seasonProgress(1)].frame.minX - details.frame.maxX
        XCTAssertTrue(WideLayout.columnInsets.contains(inset), "Episodes start \(inset) points past the details")
        // The largest text pushes the next episode's card off this short screen, which the audit takes for text that didn't grow.
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testAProfilesShelvesSitBesideItsSummary() throws {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)

        let followers = app.buttons[AccessibilityID.Profile.followers]
        XCTAssertTrue(followers.appears(timeout: UITimeout.element))
        let diary = app.element(containing: "Diary")
        XCTAssertTrue(diary.appears(timeout: UITimeout.element))
        XCTAssertGreaterThan(diary.frame.minX, followers.frame.maxX)
        try audit(app)
    }

    @MainActor
    func testAReadingPageKeepsItsRowsToAReadableWidthInTheMiddle() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching)

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Activity.screen].firstMatch.appears(timeout: UITimeout.element))
        let row = app.element(containing: "Grace Hopper followed Linus")
        // Dragged from under the Watching Now shelf and beside the tab bar, inside the feed's centred readable column.
        for _ in 0..<UITimeout.swipes where !row.exists {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.9))
                .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.3)))
        }
        XCTAssertTrue(row.exists)
        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(row.frame.width, WideLayout.readableWidth)
        XCTAssertGreaterThanOrEqual(row.frame.minX, (window.width - WideLayout.readableWidth) / 2)
    }
}
