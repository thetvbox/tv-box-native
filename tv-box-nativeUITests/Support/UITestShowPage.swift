import XCTest

/// Opening a show's page and what its menu holds.
extension XCUIApplication {
    @MainActor
    func openShow(_ name: String = UILaunch.sampleShow) {
        openSearch()
        element(containing: name).tapWhenReady()
        let share = buttons[AccessibilityID.ShowDetail.share]
        XCTAssertTrue(share.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element), "The zoom into the show never settled")
        XCTAssertTrue(showLead.appears(timeout: UITimeout.element))
    }

    /// The card a show's page leads with: its next episode, or how the show stands with nothing out to watch.
    @MainActor
    var showLead: XCUIElement {
        let names = [AccessibilityID.ShowDetail.nextUp, AccessibilityID.ShowDetail.standing]
        return descendants(matching: .any).matching(NSPredicate(format: "identifier IN %@", names)).firstMatch
    }

    /// Opens a show's list picker from its menu.
    @MainActor
    func openShowLists() {
        chooseFromOverflowMenu("Add to List…")
        XCTAssertTrue(buttons[AccessibilityID.ShowDetail.newList].appears(timeout: UITimeout.element))
    }

    /// Closes Safari's in-app view.
    @MainActor
    func closeBrowser() {
        buttons.matching(NSPredicate(format: "label IN %@", UITestLabel.browserClose)).firstMatch.tapWhenReady()
    }

    /// Opens where a show streams from its menu.
    @MainActor
    func openShowServices() {
        chooseFromOverflowMenu("Change Service…")
        XCTAssertTrue(navigationBars["Where to Watch"].appears(timeout: UITimeout.navigation))
    }
}
