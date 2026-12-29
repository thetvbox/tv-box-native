import XCTest

/// Finding people by searching, following those open to anyone, and asking everyone else.
final class MembersUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testNobodyIsListedUntilTheyreSearchedForExceptFollowersToFollowBack() {
        let app = UILaunch.findPeople()

        XCTAssertTrue(app.buttons[AccessibilityID.Members.row("ada")].appears(timeout: UITimeout.element), "Ada follows you")
        XCTAssertFalse(app.buttons[AccessibilityID.Members.row("linus")].exists)
        XCTAssertFalse(app.buttons[AccessibilityID.Members.row("grace")].exists)
        app.findPerson("linus")
        XCTAssertFalse(app.buttons[AccessibilityID.Members.row("ada")].exists)
    }

    @MainActor
    func testAskingSomeonePrivateShowsRequestedAndATapTakesItBack() {
        let app = UILaunch.findPeople()
        app.findPerson("linus")
        let follow = app.buttons[AccessibilityID.Members.follow("linus")]

        follow.tap()
        XCTAssertTrue(follow.waitForLabel(containing: "Requested"))
        follow.tap()
        XCTAssertTrue(follow.waitForLabel(containing: "Follow linus"))
    }

    @MainActor
    func testUnfollowingSomeonePrivateAsksFirst() {
        let app = UILaunch.findPeople()
        app.findPerson("grace")
        let row = app.buttons[AccessibilityID.Members.row("grace")]
        let follow = app.buttons[AccessibilityID.Members.follow("grace")]
        XCTAssertTrue(follow.waitForLabel(containing: "Following"))

        row.swipeLeft()
        app.tapSwipeAction("Unfollow")
        XCTAssertTrue(app.element(containing: "You'll have to ask again").appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Members.confirmUnfollow].firstMatch.tapWhenReady()

        XCTAssertTrue(follow.waitForLabel(containing: "Follow grace"))
    }

    @MainActor
    func testSearchingThatFailsCanBeTriedAgainAndANameNobodyHasOffersToInvite() {
        let app = UILaunch.findPeople(extraArguments: [UILaunch.failArgument, Fault.findPeople])
        let field = app.searchFields.firstMatch
        field.tapWhenReady()
        field.typeText("zz")

        app.retry(AccessibilityID.Members.retry)

        XCTAssertTrue(app.element(containing: "No One Found").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons["Invite Friends"].exists)
    }

    @MainActor
    func testAddFriendsHasOneInvitePageAndOpensFromFriendsAndFromYourProfile() {
        let app = UILaunch.findPeople()
        checkInvitation(in: app)

        app.openTab("Profile")
        app.buttons[AccessibilityID.Profile.addFriends].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Add Friends"].appears(timeout: UITimeout.navigation))
        checkInvitation(in: app)
    }

    @MainActor
    private func checkInvitation(in app: XCUIApplication) {
        app.buttons[AccessibilityID.Members.invite].firstMatch.tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.Members.code).appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Members.shareLink].exists)
        app.buttons["Close"].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.Members.code).disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testAnAtNameInTheSearchTabFindsPeopleToo() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openTab("Search")
        let field = app.searchFields.firstMatch
        field.tapWhenReady()
        field.typeText("@linus")

        app.buttons[AccessibilityID.Members.row("linus")].tapWhenReady()

        XCTAssertTrue(app.anyElement(AccessibilityID.MemberProfile.locked).appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAFriendsNameTypedAmongShowsIsOneTapFromFindingThem() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("linus\n")
        let find = app.buttons[AccessibilityID.Search.findFriend]
        app.scroll(to: find)
        find.tap()
        app.buttons[AccessibilityID.Members.row("linus")].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.MemberProfile.locked).appears(timeout: UITimeout.element))
    }
}
