import XCTest

extension XCUIApplication {
    /// Marks a Home tile's next episode watched from its long-press menu, such as "S1, E4".
    @MainActor
    func markNextFromHome(_ tile: XCUIElement, _ episode: String) {
        tile.press(forDuration: UITimeout.longPress)
        buttons["Mark \(episode) Watched"].tapWhenReady()
    }

    /// Waits for a show's Home tile to finish loading its next episode.
    @MainActor
    func waitForHomeTile(_ showID: Int) {
        XCTAssertTrue(buttons[AccessibilityID.Home.card(showID)].waitForLabel(containing: "Season"))
    }
}
