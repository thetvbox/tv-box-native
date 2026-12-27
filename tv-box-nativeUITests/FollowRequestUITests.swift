import XCTest

/// Answering people who ask to follow, and what someone private shows until they let you in.
final class FollowRequestUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openRequests(extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.requests] + extraArguments)
        app.buttons[AccessibilityID.Members.requests].tapWhenReady()
        // iOS 18 can drop a tap on a page still sliding in.
        app.navigationBars["Follow Requests"].waitForStillness()
        return app
    }

    @MainActor
    func testAcceptingARequestOffersToFollowBackAndTheRequestLeavesActivity() {
        let app = openRequests()

        app.buttons[AccessibilityID.Members.accept("katherine")].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.Members.follow("katherine")].waitForLabel(containing: "Follow katherine back"))
        app.goBack()
        XCTAssertTrue(app.element(containing: "Grace Hopper rated Slow Horses").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.Members.requests].exists)
    }

    @MainActor
    func testDecliningTakesTheRequestAwayAndAFailurePutsItBack() {
        let app = openRequests(extraArguments: [UILaunch.failArgument, Fault.answerRequest])
        let decline = app.buttons[AccessibilityID.Members.decline("katherine")]

        decline.tapWhenReady()
        XCTAssertTrue(app.alerts["Couldn't Save"].appears(timeout: UITimeout.element))
        app.alerts.buttons.firstMatch.tap()
        decline.tapWhenReady()

        XCTAssertTrue(app.element(containing: "No Follow Requests").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testANotificationAboutARequestOpensEveryoneWaiting() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.requests])
        app.waitForHome()
        app.buttons[AccessibilityID.Notifications.bell].tapWhenReady()

        app.element(containing: "@katherine wants to follow you").tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.Members.accept("katherine")].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAPrivateProfileShowsOnlyWhoTheyAreAndThatYouveAsked() {
        let app = UILaunch.findPeople(extraArguments: [UILaunch.failArgument, Fault.memberCard])
        app.findPerson("linus")
        app.buttons[AccessibilityID.Members.row("linus")].tap()
        app.retry(AccessibilityID.MemberProfile.retry)

        XCTAssertTrue(app.element(containing: "Only people @linus approves").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.MemberProfile.compare].exists)
        app.buttons[AccessibilityID.MemberProfile.follow].tap()

        XCTAssertTrue(app.element(containing: "You've asked to follow @linus").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testUnfollowingSomeonePrivateClosesTheirProfile() {
        let app = UILaunch.findPeople()
        app.findPerson("grace")
        app.buttons[AccessibilityID.Members.row("grace")].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))

        app.buttons[AccessibilityID.MemberProfile.follow].tap()
        app.buttons[AccessibilityID.Members.confirmUnfollow].firstMatch.tapWhenReady()

        XCTAssertTrue(app.anyElement(AccessibilityID.MemberProfile.locked).appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAFollowerCanBeRemoved() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.buttons[AccessibilityID.Profile.followers].tap()
        let row = app.buttons[AccessibilityID.Members.row("ada")]
        XCTAssertTrue(row.appears(timeout: UITimeout.element))

        row.press(forDuration: UITimeout.longPress)
        app.buttons["Remove @ada…"].tapWhenReady()
        app.buttons[AccessibilityID.Members.confirmRemove].firstMatch.tapWhenReady()

        XCTAssertTrue(app.element(containing: "No Followers Yet").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testASharedLinkOpensThePersonsProfile() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()

        app.open(try XCTUnwrap(URL(string: "https://thetvbox.github.io/#/u/ada")))

        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))
    }
}
