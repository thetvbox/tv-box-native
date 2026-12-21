import XCTest

extension ScreenTourUITests {
    /// Picks for You with Apple Intelligence's reasons, then a plain-words search and what it understood.
    @MainActor
    func testPicksAndAsk() {
        let app = launch(UILaunch.Scenario.watching, [UILaunch.intelligenceArgument])
        app.waitForHome()
        app.openSearch()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.picks).appears())
        capture(app, "47a-search-picks")
        app.searchFields.firstMatch.tapAndType("finished dramas to binge")
        let ask = app.buttons[AccessibilityID.Search.ask]
        XCTAssertTrue(ask.appears())
        capture(app, "47b-search-ask")
        ask.tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.askAnswer).appears())
        capture(app, "47c-search-answer")
    }

    /// Reactions under friends' entries and the palette in a row's menu.
    @MainActor
    func testReactions() {
        let app = launch(UILaunch.Scenario.watching)
        app.waitForHome()
        app.openTab("Activity")
        app.buttons["Everyone"].tapWhenReady()
        XCTAssertTrue(app.buttons["Fire, 1 reaction"].appears())
        capture(app, "48a-activity-reactions")
        let row = app.element(containing: "Grace Hopper rated Slow Horses")
        app.scroll(toExisting: row)
        row.press(forDuration: UITimeout.longPress)
        XCTAssertTrue(app.buttons["Love"].appears())
        capture(app, "48b-activity-react-menu")
        app.buttons["Love"].tap()
    }

    /// A list's shows with grab handles, ready to be put in order.
    @MainActor
    func testListOrder() {
        let app = launch(UILaunch.Scenario.watching)
        app.waitForHome()
        app.openTab("Profile")
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].appears())
        app.openProfileList("Weekend Binges")
        app.chooseFromOverflowMenu("Reorder Shows")
        XCTAssertTrue(app.anyElement(AccessibilityID.ListDetail.reorderSheet).appears())
        capture(app, "48c-list-reorder")
    }
}
