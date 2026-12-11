import XCTest

final class ActivityUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openActivity() -> XCUIApplication {
        UILaunch.activity(scenario: UILaunch.Scenario.watching)
    }

    @MainActor
    private func showEveryone(_ app: XCUIApplication) {
        app.buttons["Everyone"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testFollowingShowsThePeopleYouFollowAndEveryoneShowsTheGroup() {
        let app = openActivity()

        XCTAssertTrue(app.element(containing: "Grace Hopper rated Slow Horses").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Grace Hopper followed Linus").exists)
        XCTAssertFalse(app.element(containing: "Ada Lovelace").exists)

        showEveryone(app)
        app.scroll(toExisting: app.element(containing: "Ada Lovelace followed you"))
        app.scroll(toExisting: app.element(containing: "Someone rated Shōgun"))
    }

    @MainActor
    func testAFeedThatCannotRefreshKeepsItsRowsAndSaysWhy() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.failArguments(Fault.activity, after: 1))
        let row = app.element(containing: "Grace Hopper rated Slow Horses")
        XCTAssertTrue(row.appears(timeout: UITimeout.element))

        app.pullToRefresh()

        XCTAssertTrue(app.element(containing: "You appear to be offline").appears(timeout: UITimeout.element))
        XCTAssertTrue(row.exists)
    }

    @MainActor
    func testUnfollowingTheOnlyFriendWatchingEmptiesTheFeedUntilYouFollowSomeoneQuieter() {
        let app = openActivity()
        app.buttons[AccessibilityID.Activity.seeAllWatching].tapWhenReady()
        let tile = app.element(containing: "@grace · 5 of 8")
        XCTAssertTrue(tile.appears(timeout: UITimeout.element))

        tile.press(forDuration: UITimeout.longPress)
        app.buttons["Unfollow @grace"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Nobody's Watching Right Now").appears(timeout: UITimeout.element))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Find People"].tapWhenReady()
        let linus = app.buttons[AccessibilityID.Members.row("linus")]
        XCTAssertTrue(linus.appears(timeout: UITimeout.element))
        linus.swipeLeft()
        app.buttons["Follow"].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Members.follow("linus")].waitForLabel(containing: "Following"))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        XCTAssertTrue(app.element(containing: "Nothing New Yet").appears(timeout: UITimeout.element))
        app.buttons["See Everyone"].tap()
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testWatchingNowShowsFriendsShowsAndOpensTheFullGrid() {
        let app = openActivity()
        let shelf = app.descendants(matching: .any)[AccessibilityID.Activity.watching]
        XCTAssertTrue(shelf.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "@grace · 5 of 8").exists)

        app.buttons[AccessibilityID.Activity.seeAllWatching].tap()

        XCTAssertTrue(app.navigationBars["Watching Now"].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testARunOfRatingsFoldsIntoOneLineWithItsPostersAndItsPersonsMenu() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.heavyArgument])
        app.buttons["Everyone"].tapWhenReady()

        // Only a run's line names the shows it starts with.
        let burst = app.element(containing: "including New Show 1")
        app.scroll(toExisting: burst)
        XCTAssertTrue(burst.label.hasPrefix("Ada Lovelace rated 7 shows"))
        XCTAssertTrue(app.element(containing: "and 2 more").exists)
        burst.press(forDuration: UITimeout.longPress)
        app.buttons["Compare with @ada"].tapWhenReady()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Compare.match].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testARowOpensItsShow() {
        let app = openActivity()
        showEveryone(app)

        app.element(containing: "Ada Lovelace finished Andor").tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testALongPressOpensTheMembersDiaryOfTheShow() {
        let app = openActivity()
        let row = app.element(containing: "Grace Hopper rated Slow Horses")
        XCTAssertTrue(row.appears(timeout: UITimeout.element))

        row.press(forDuration: UITimeout.longPress)
        app.buttons["@grace's Diary of Slow Horses"].tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ShowDiary.screen].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "4.5").exists)
    }

    @MainActor
    func testADiaryOfAShowSomeoneOnlyRatedASeasonOfSaysNothingIsLogged() {
        let app = openActivity()
        let row = app.element(containing: "Grace Hopper rated Season 1 of Andor")
        XCTAssertTrue(row.appears(timeout: UITimeout.element))

        row.press(forDuration: UITimeout.longPress)
        app.buttons["@grace's Diary of Andor"].tapWhenReady()

        XCTAssertTrue(app.element(containing: "Nothing Logged").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testALongPressOpensTheMembersProfile() {
        let app = openActivity()
        let row = app.element(containing: "Grace Hopper rated Slow Horses")
        XCTAssertTrue(row.appears(timeout: UITimeout.element))

        row.press(forDuration: UITimeout.longPress)
        app.buttons["View @grace's Profile"].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.follow].appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.follow].label.contains("Following"))
    }

    @MainActor
    func testNewActivityArrivesLive() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.liveActivityArgument])
        XCTAssertTrue(app.element(containing: "Grace Hopper rated Slow Horses").appears(timeout: UITimeout.element))

        XCTAssertTrue(app.element(containing: "Grace Hopper rated Andor").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "New, Grace Hopper rated Andor").exists)
    }

    @MainActor
    func testFollowingNobodyOffersToFindPeople() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.ready)

        app.buttons["Following"].tapWhenReady()
        app.buttons["Find People"].tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Members.screen].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testARowFollowsWhoItMentionsAndSavesItsShow() {
        let app = openActivity()
        let follow = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "activity.follow.")).firstMatch
        app.scroll(to: follow)
        follow.tap()
        XCTAssertTrue(follow.disappears(timeout: UITimeout.element), "Once followed, the row stops offering it")

        // A row's long press offers saving too.
        let row = app.element(containing: "Grace Hopper rated Slow Horses")
        app.scroll(to: row)
        let add = app.buttons["Add to Watchlist"]
        let remove = app.buttons["Remove from Watchlist"]
        row.press(forDuration: UITimeout.longPress)
        XCTAssertTrue(UIWait.until(UITimeout.element) { add.exists || remove.exists })
        let (first, then) = add.exists ? (add, remove) : (remove, add)
        first.tap()
        // The Undo banner now covers the row's lower half, so the second press goes near its top.
        row.waitForStillness()
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).press(forDuration: UITimeout.longPress)
        XCTAssertTrue(then.appears(timeout: UITimeout.element), "The menu offers the opposite once it's done")
        then.tap()

        // The bookmark chip beside the row does the same in one tap.
        let chip = app.buttons[AccessibilityID.Activity.save(ShowID.slowHorses)]
        app.scroll(to: chip)
        let before = chip.label
        chip.tap()
        XCTAssertTrue(UIWait.until(UITimeout.element) { chip.label != before }, "The chip flips between Add and Remove")
    }
}
