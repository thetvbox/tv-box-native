import XCTest

/// Helpers for elements iOS 18 reports differently: its Back button, menus it calls unhittable, and rows already scrolled past.
extension XCUIApplication {
    /// The navigation bar's Back button: found by name, since iPhone Duo moves it into a side toolbar, or first in the bar on iOS 18.
    @MainActor
    var backButton: XCUIElement {
        let named = buttons["BackButton"].firstMatch
        return named.exists ? named : navigationBars.firstMatch.buttons.firstMatch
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
        let bars = SystemBars(self)
        let top = bars.navigation.isEmpty ? bars.screen.minY : bars.navigation.maxY
        let bottom = bars.tab.isEmpty ? bars.screen.maxY : bars.tab.minY
        return element.frame.minY >= top && element.frame.maxY <= bottom
    }

    @MainActor
    func isAboveTheBar(_ element: XCUIElement) -> Bool {
        guard element.exists else { return false }
        let bar = SystemBars(self).navigation
        return element.frame.midY < (bar.isEmpty ? 0 : bar.maxY)
    }
}
