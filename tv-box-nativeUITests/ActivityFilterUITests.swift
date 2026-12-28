import XCTest

final class ActivityFilterUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openFeed() -> XCUIApplication {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.friends])
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testOneMenuOverTheFeedSaysWhatItShowsAndPicksAnotherKind() {
        let app = openFeed()
        let finished = app.element(containing: "Ada Lovelace finished Andor")
        let kind = app.buttons[AccessibilityID.Activity.kind]
        kind.tapWhenReady()
        app.buttons["Follows"].tapWhenReady()

        XCTAssertTrue(finished.disappears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Grace Hopper followed Ada").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Activity.seeAllWatching].exists, "what friends are watching stays")
        kind.tapWhenReady()
        app.buttons["All Activity"].tapWhenReady()
        XCTAssertTrue(finished.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testWatchingNowIsFriendByFriendAndANameOpensTheirProfile() {
        let app = openFeed()
        let shelf = app.anyElement(AccessibilityID.Activity.watching)
        XCTAssertTrue(shelf.button(containing: "Grace, The Bear, and 1 more").appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Activity.seeAllWatching].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Watching Now"].appears(timeout: UITimeout.element))

        let grace = app.buttons[AccessibilityID.Activity.friend("grace")]
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Severance").exists, "every show of hers")
        app.waitForStillness()
        grace.tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.MemberProfile.screen).appears(timeout: UITimeout.element))
    }

    @MainActor
    func testWatchingNowCutsAFriendOffAtTheEdgeWhenThereAreMore() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.crowd])
        let shelf = app.anyElement(AccessibilityID.Activity.watching)
        XCTAssertTrue(shelf.button(containing: "Grace, The Bear").appears(timeout: UITimeout.element))
        app.waitForStillness()

        let edge = app.frame.maxX
        let tiles = shelf.buttons.allElementsBoundByIndex.map(\.frame)
        XCTAssertTrue(tiles.contains { $0.minX < edge && $0.maxX > edge }, "part of a friend shows there's more to swipe to")
    }

    @MainActor
    func testALongPressComparesWithSomeoneAndUnfollowsThemWithAnUndo() {
        let app = openFeed()
        let row = app.element(containing: "Ada Lovelace finished Andor")

        row.press(forDuration: UITimeout.longPress)
        app.buttons["Compare with @ada"].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.Compare.match).appears(timeout: UITimeout.element))
        app.goBack()

        row.press(forDuration: UITimeout.longPress)
        app.buttons["Unfollow @ada"].tapWhenReady()
        XCTAssertTrue(row.disappears(timeout: UITimeout.element), "only people followed are in the feed")
        // iOS 18 drops a tap while the menu is still closing.
        app.waitForStillness()
        app.buttons[AccessibilityID.Undo.button].tapWhenReady()
        XCTAssertTrue(row.appears(timeout: UITimeout.element))
    }
}
