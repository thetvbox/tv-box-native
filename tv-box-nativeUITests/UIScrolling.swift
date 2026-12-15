import XCTest

/// Moving a page until what a test needs is on screen, clear of the bars that float over it.
extension XCUIApplication {
    private static let barClearance: CGFloat = 24

    @MainActor
    func scroll(to element: XCUIElement, up: Bool = true, limit: Int = UITimeout.swipes) {
        var swipes = 0
        // An element not found ahead may have been scrolled past, so the search then heads back the other way.
        while !isUncovered(element), swipes < limit * 2 {
            if (swipes < limit) == up { swipeUp(velocity: .slow) } else { swipeDown(velocity: .slow) }
            swipes += 1
        }
        XCTAssertTrue(element.isHittable, "\(element) never scrolled into view")
    }

    @MainActor
    func isUncovered(_ element: XCUIElement) -> Bool {
        guard element.exists, element.isHittable || element.elementType == .other else { return false }
        let bars = SystemBars(self)
        let barTop = bars.tab.isEmpty ? bars.screen.maxY : bars.tab.minY
        // A missing toast's snapshot retries for seconds, so check it exists; a snapshot then, since the toast can leave mid-check.
        let toast = otherElements[AccessibilityID.Undo.toast]
        let toastTop = toast.exists ? (try? toast.snapshot())?.frame.minY ?? barTop : barTop
        // Judged by its middle, where a tap lands, since content runs on under iOS 26's floating bar.
        return element.frame.midY <= min(barTop, toastTop)
    }

    /// Drags the screen's content down from near the top, as a finger pulls a list to refresh it.
    @MainActor
    func pullToRefresh() {
        let start = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        start.press(forDuration: UITimeout.poll, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)))
    }

    @MainActor
    func scroll(toExisting element: XCUIElement) {
        var swipes = 0
        while !element.exists, swipes < UITimeout.swipes {
            swipeUp(velocity: .slow)
            swipes += 1
        }
        XCTAssertTrue(element.exists, "\(element) never appeared")
    }

    /// Scrolls to an element, then drags it on until all of it clears the bar, as iOS 26's floating bar covers the page's foot.
    @MainActor
    func scroll(toWhole element: XCUIElement) {
        scroll(to: element)
        let bars = SystemBars(self)
        let overlap = element.frame.maxY - (bars.tab.isEmpty ? bars.screen.maxY : bars.tab.minY)
        guard overlap > 0 else { return }
        let start = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let end = start.withOffset(CGVector(dx: 0, dy: -(overlap + Self.barClearance)))
        start.press(forDuration: UITimeout.poll, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: UITimeout.poll)
        waitForStillness()
    }
}
