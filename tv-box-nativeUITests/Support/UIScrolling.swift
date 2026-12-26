import XCTest

/// Moving a page until what a test needs is on screen, clear of the bars that float over it.
extension XCUIApplication {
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

    /// Scrolls to an element in a tab's page and lifts it clear of the tab bar's foot.
    @MainActor
    func scroll(clearOfTabBar element: XCUIElement) {
        scroll(to: element)
        // iOS 27 shrinks the bar on a pushed page to buttons it doesn't report as a tab bar, and they still take taps.
        var lifts = 0
        // Checked again after each lift, since a page still settling can take a swipe back.
        while element.frame.maxY > frame.maxY - Self.tabBarClearance, lifts < Self.lifts {
            swipeUp(velocity: .slow)
            waitForStillness()
            lifts += 1
        }
        XCTAssertLessThanOrEqual(element.frame.maxY, frame.maxY - Self.tabBarClearance, "\(element) stayed under the tab bar")
    }

    /// How many swipes may lift an element clear of the tab bar.
    private static let lifts = 3

    /// How far above the screen's bottom a row must sit to be clear of the tab bar.
    static let tabBarClearance: CGFloat = 120

    @MainActor
    func isUncovered(_ element: XCUIElement) -> Bool {
        guard element.exists, element.isHittable || element.elementType == .other else { return false }
        let tab = SystemBars.tab(self)
        // With no tab bar, as in a sheet, a tap on the home indicator's strip goes to the system instead.
        let barTop = tab.isEmpty ? SystemBars.screen(self).maxY - SystemBars.homeIndicator : tab.minY
        // A missing toast's snapshot retries for seconds, so check it exists; a snapshot then, since the toast can leave mid-check.
        let toast = otherElements[AccessibilityID.Undo.toast]
        let toastTop = toast.exists ? (try? toast.snapshot())?.frame.minY ?? barTop : barTop
        // Judged by its middle, where a tap lands, since content runs on under iOS 26's floating bar.
        return element.frame.midY <= min(barTop, toastTop, pinnedButtonTop(over: element) ?? barTop)
    }

    /// The top of a setup page's button while it floats over the page's end, where it would take the tap; nil when it's part of the page.
    @MainActor
    private func pinnedButtonTop(over element: XCUIElement) -> CGFloat? {
        let button = buttons[AccessibilityID.Form.submit]
        guard button.exists, element.identifier != AccessibilityID.Form.submit,
              !collectionViews.buttons[AccessibilityID.Form.submit].exists else { return nil }
        return button.frame.minY
    }

    /// Drags the screen's content down from near the top, as a finger pulls a list to refresh it.
    @MainActor
    func pullDown() {
        waitForStillness()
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
}

/// Helpers for elements iOS 18 reports differently: its Back button, menus it calls unhittable, and rows already scrolled past.
extension XCUIApplication {
    /// The navigation bar's Back button: found by name, since iPhone Duo moves it into a side toolbar, or first in the bar on iOS 18.
    @MainActor
    var backButton: XCUIElement {
        let named = buttons["BackButton"].firstMatch
        return named.exists ? named : navigationBars.firstMatch.buttons.firstMatch
    }

    @MainActor
    func goBack() {
        backButton.tapWhenReady()
    }

    @MainActor
    func tapMenu(_ menu: XCUIElement, up: Bool = true) {
        scroll(toMenu: menu, up: up)
        menu.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    /// Scrolls a menu button into view, judged by where it sits, since iOS 18 calls a menu in a scroll view unhittable.
    @MainActor
    func scroll(toMenu menu: XCUIElement, up: Bool = true) {
        var swipes = 0
        while !isOnScreen(menu), swipes < UITimeout.swipes * 2 {
            let ahead = (swipes < UITimeout.swipes) == up && !isAboveTheBar(menu)
            if ahead { swipeUp(velocity: .slow) } else { swipeDown(velocity: .slow) }
            swipes += 1
        }
        XCTAssertTrue(isOnScreen(menu), "\(menu) never scrolled into view")
    }

    @MainActor
    func isOnScreen(_ element: XCUIElement) -> Bool {
        guard element.exists else { return false }
        let screen = SystemBars.screen(self), navigation = SystemBars.navigation(self), tab = SystemBars.tab(self)
        let top = navigation.isEmpty ? screen.minY : navigation.maxY
        let bottom = tab.isEmpty ? screen.maxY : tab.minY
        return element.frame.minY >= top && element.frame.maxY <= bottom
    }

    @MainActor
    func isAboveTheBar(_ element: XCUIElement) -> Bool {
        guard element.exists else { return false }
        let bar = SystemBars.navigation(self)
        return element.frame.midY < (bar.isEmpty ? 0 : bar.maxY)
    }
}
