import XCTest

extension XCUIApplication {
    /// Marks a Home tile's next episode watched from its long-press menu, such as "S1, E4".
    @MainActor
    func markNextFromHome(_ tile: XCUIElement, _ episode: String) {
        tile.press(forDuration: UITimeout.longPress)
        buttons["Mark \(episode) Watched"].tapWhenReady()
    }

    /// Taps Undo on the toast once it has slid up and come to rest, rather than where it started.
    @MainActor
    func tapUndo() {
        let undo = buttons[AccessibilityID.Undo.button]
        XCTAssertTrue(undo.appears(timeout: UITimeout.element))
        waitForStillness()
        undo.tap()
    }

    /// Waits for a show's Home tile to finish loading its next episode.
    @MainActor
    func waitForHomeTile(_ showID: Int) {
        XCTAssertTrue(buttons[AccessibilityID.Home.card(showID)].waitForLabel(containing: "Season"))
    }
}

extension Fault {
    /// Removing a show from a list of the member's rows: the watchlist, dropped, or hidden from Home.
    static let removeRow = "delete(userID:showID:)"
}
