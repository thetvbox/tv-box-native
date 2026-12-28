import XCTest

/// Taps a real notification on the Home Screen, as a person would, since only the system can deliver one.
final class PushTapUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Answers iOS's notification prompt when it asks, which is over before the push arrives.
    @MainActor
    private func allowNotifications(_ springboard: XCUIApplication) {
        let allow = springboard.buttons["Allow"]
        if allow.appears(timeout: UITimeout.systemPrompt) { allow.tap() }
    }

    @MainActor
    func testTappingAFriendsRatingFromTheHomeScreenOpensItsShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.localPush])
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        allowNotifications(springboard)
        app.waitForHome()
        XCUIDevice.shared.press(.home)

        let banner = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "rated a show")).firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: UITimeout.element), "the system shows the notification")
        banner.tap()

        XCTAssertTrue(app.wait(for: .runningForeground, timeout: UITimeout.element), "the app opens rather than closing")
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element), "on the show the push is about")
    }

    @MainActor
    func testTappingTheWeeklyDigestOpensActivity() {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.localPush, UITestArgument.localDigest]
        )
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        allowNotifications(springboard)
        app.waitForHome()

        // The banner comes in over the app itself, the way a member sees it while using TV Box.
        let digest = NSPredicate(format: "label CONTAINS %@", "Your Friends This Week")
        let banner = springboard.descendants(matching: .any).matching(digest).firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: UITimeout.element), "the system shows the digest")
        banner.tap()

        XCTAssertTrue(app.anyElement(AccessibilityID.Activity.screen).appears(timeout: UITimeout.element), "on Activity")
    }

    @MainActor
    func testTappingANewEpisodeOpensItsShowOnHome() {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.localPush, UITestArgument.localEpisode]
        )
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        allowNotifications(springboard)
        app.waitForHome()

        let episode = NSPredicate(format: "label CONTAINS %@", "Episode 5 comes out today")
        let banner = springboard.descendants(matching: .any).matching(episode).firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: UITimeout.element), "the system shows the alert")
        banner.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element), "on the show it's about")
        app.goBack()
        app.waitForHome()
    }
}
