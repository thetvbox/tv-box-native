import XCTest

/// A profile with nothing on it yet, and the follow lists when they can't load.
final class ProfileEmptyUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testANewProfileSaysWhatWillFillItsListsAndRatings() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.ready)

        app.buttons[AccessibilityID.Profile.followers].tapWhenReady()
        XCTAssertTrue(app.element(containing: "No Followers Yet").appears(timeout: UITimeout.navigation))
        app.navigationBars.buttons.firstMatch.tap()

        app.buttons[AccessibilityID.Profile.library("ratings")].tapWhenReady()
        XCTAssertTrue(app.element(containing: "No Ratings Yet").appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testAFollowListThatCannotLoadOffersToTryAgain() {
        let app = UILaunch.failing(Fault.members, times: UITimeout.retries)
        app.waitForHome()
        app.openTab("Profile")

        app.buttons[AccessibilityID.Profile.following].tapWhenReady()

        app.retry(AccessibilityID.Profile.retryFollowList)
        XCTAssertTrue(app.element(containing: "Grace Hopper").appears(timeout: UITimeout.element))
    }
}
