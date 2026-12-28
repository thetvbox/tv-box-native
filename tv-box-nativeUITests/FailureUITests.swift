import XCTest

final class FailureUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAnAccountThatCannotLoadOffersTryAgainAndSignOut() {
        let app = UILaunch.failing(Fault.account, times: 2)

        app.buttons[AccessibilityID.AccountError.retry].tapWhenReady()
        app.buttons[AccessibilityID.AccountError.signOut].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.email].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testHomeRetriesAfterAFailedLoadAndSaysWhyASaveFailed() {
        let app = UILaunch.failing(Fault.home, Fault.markWatched)
        app.retry(AccessibilityID.Home.retry)

        let tile = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "home.card.")).firstMatch
        XCTAssertTrue(tile.appears(timeout: UITimeout.element))
        tile.press(forDuration: UITimeout.longPress)
        app.button(startingWith: "Mark S").tapWhenReady()

        XCTAssertTrue(app.alerts["Couldn't Save"].appears(timeout: UITimeout.element))
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue(app.alerts.firstMatch.disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testActivityRetriesAfterAFailedLoad() {
        let app = UILaunch.failing(Fault.activity, times: 3)
        app.waitForHome()

        app.openTab("Activity")
        app.retry(AccessibilityID.Activity.retry)

        XCTAssertTrue(app.element(containing: "Grace Hopper rated Slow Horses").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testProfileRetriesAfterAFailedLoadAndFindPeopleSaysWhyFollowersAreMissing() {
        // Activity and Find People each read who's known once before the pull.
        let app = UILaunch.failing(Fault.profile, Fault.profile, Fault.profile, Fault.members, Fault.members)
        app.waitForHome()

        app.openTab("Profile")
        app.retry(AccessibilityID.Profile.retry)
        app.openTab("Activity")
        app.buttons[AccessibilityID.Activity.findPeople].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Members.invite].appears(timeout: UITimeout.element), "searching and inviting still work")
        app.pullDown()

        XCTAssertTrue(app.element(containing: "Ada Lovelace").appears(timeout: UITimeout.element))
    }
}
