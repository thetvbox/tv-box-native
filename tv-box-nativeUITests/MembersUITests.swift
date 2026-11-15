import XCTest

final class MembersUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAMemberIsFollowedBySwipingAndUnfollowedFromTheirRowsMenu() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.buttons[AccessibilityID.Profile.members].tap()
        let row = app.buttons[AccessibilityID.Members.row("linus")]
        let follow = app.buttons[AccessibilityID.Members.follow("linus")]
        XCTAssertTrue(row.appears(timeout: UITimeout.element))

        row.swipeLeft()
        app.buttons["Follow"].tapWhenReady()
        XCTAssertTrue(follow.waitForLabel(containing: "Following"))
        row.press(forDuration: UITimeout.longPress)
        app.buttons["Unfollow @linus"].tapWhenReady()

        XCTAssertTrue(UIWait.until(UITimeout.element) { !follow.label.contains("Following") })
    }

    @MainActor
    func testMembersThatFailToRefreshStayListedAndSayWhy() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.failArguments(Fault.members, after: 2))
        app.buttons[AccessibilityID.Profile.members].tap()
        let grace = app.element(containing: "Grace Hopper")
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))

        app.pullToRefresh()

        XCTAssertTrue(app.element(containing: "You appear to be offline").appears(timeout: UITimeout.element))
        XCTAssertTrue(grace.exists)
    }

    @MainActor
    func testComparingWithSomeoneWhoSharesNoRatingsSaysSo() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.buttons[AccessibilityID.Profile.members].tap()

        app.buttons[AccessibilityID.Members.row("linus")].tapWhenReady()
        app.buttons[AccessibilityID.MemberProfile.compare].tapWhenReady()

        let noOverlap = app.element(containing: "No Overlap Yet")
        app.scroll(to: noOverlap)
        XCTAssertTrue(noOverlap.exists)
    }
}
