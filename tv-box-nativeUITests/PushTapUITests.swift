import XCTest

/// Taps a real notification on the Home Screen, as a person would, since only the system can deliver one.
final class PushTapUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTappingAFriendsRatingFromTheHomeScreenOpensItsShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.localPushArgument])
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: UITimeout.navigation) { allow.tap() }
        app.waitForHome()
        XCUIDevice.shared.press(.home)

        let banner = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "rated a show")).firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: UITimeout.element), "the system shows the notification")
        banner.tap()

        XCTAssertTrue(app.wait(for: .runningForeground, timeout: UITimeout.element), "the app opens rather than closing")
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element), "on the show the push is about")
    }
}
