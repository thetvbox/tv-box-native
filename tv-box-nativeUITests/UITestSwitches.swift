import XCTest

/// Where in an element a test taps, as a share of its width or height.
enum UITapSpot {
    static let middle = 0.5
    static let switchControl = 0.92
}

extension XCUIElement {
    /// Flips a switch in a list by tapping the control at its trailing edge; a tap in the row's middle lands on the words.
    @MainActor
    func flipWhenReady() {
        XCTAssertTrue(appears())
        coordinate(withNormalizedOffset: CGVector(dx: UITapSpot.switchControl, dy: UITapSpot.middle)).tap()
    }
}
