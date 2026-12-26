import XCTest

extension XCUIApplication {
    /// The action a swipe revealed on a row; iOS 18.x now exposes one as text rather than a button, so this finds either.
    @MainActor
    func tapSwipeAction(_ label: String) {
        let button = buttons[label]
        let texts = staticTexts.matching(NSPredicate(format: "label == %@", label))
        // A swipe action sits at the screen's right edge, past any button in the row with the same word.
        let revealed = { texts.allElementsBoundByIndex.last { $0.frame.maxX >= self.frame.maxX - Self.swipeEdgeSlack } }
        XCTAssertTrue(UIWait.until(UITimeout.element) { button.exists || revealed() != nil }, "the swipe shows \(label)")
        if button.exists {
            button.tap()
        } else if let action = revealed() {
            waitForStillness()
            // Tapped by its place on screen: text isn't hittable, and making it so would close the swipe.
            action.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }

    /// How far in from the screen's right edge a revealed swipe action may end.
    private static let swipeEdgeSlack: CGFloat = 40

    /// Marks a Home tile's next episode watched from its long-press menu, such as "S1, E4".
    @MainActor
    func markNextFromHome(_ tile: XCUIElement, _ episode: String) {
        tile.press(forDuration: UITimeout.longPress)
        buttons["Mark \(episode) Watched"].tapWhenReady()
    }

    /// Taps a button once the screen is still, for one that arrives moving, like the undo toast or a page under a closing sheet.
    @MainActor
    func tapWhenSettled(_ identifier: String) {
        let button = buttons[identifier].firstMatch
        XCTAssertTrue(button.appears(timeout: UITimeout.element))
        waitForStillness()
        button.tap()
    }

    @MainActor
    func tapUndo() {
        tapWhenSettled(AccessibilityID.Undo.button)
    }

    /// Waits for a show's Home tile to finish loading its next episode.
    @MainActor
    func waitForHomeTile(_ showID: Int) {
        XCTAssertTrue(buttons[AccessibilityID.Home.card(showID)].waitForLabel(containing: "Season"))
    }
}
