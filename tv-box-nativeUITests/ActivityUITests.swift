import XCTest

final class ActivityUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Activity with Grace followed, or Ada as well.
    @MainActor
    private func openActivity(followingAda: Bool = false) -> XCUIApplication {
        let app = UILaunch.activity(
            scenario: UILaunch.Scenario.watching, extraArguments: followingAda ? [UITestArgument.friends] : []
        )
        if followingAda {
            XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
        }
        return app
    }

    @MainActor
    func testTheFeedShowsOnlyThePeopleYouFollow() {
        let app = openActivity()

        XCTAssertTrue(app.element(containing: "Grace Hopper rated Slow Horses").appears(timeout: UITimeout.element))
        app.scroll(toExisting: app.element(containing: "Grace Hopper followed Ada"))
        XCTAssertFalse(app.element(containing: "Ada Lovelace finished").exists)
    }

    @MainActor
    func testAFeedThatCannotRefreshKeepsItsRowsAndSaysWhy() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.failArguments(Fault.activity, after: 1))
        let row = app.element(containing: "Grace Hopper rated Slow Horses")
        XCTAssertTrue(row.appears(timeout: UITimeout.element))

        app.pullDown()

        XCTAssertTrue(app.element(containing: "You appear to be offline").appears(timeout: UITimeout.element))
        XCTAssertTrue(row.exists)
    }

    @MainActor
    func testUnfollowingTheOnlyFriendEmptiesTheFeedUntilYouFollowSomeoneElse() {
        let app = openActivity()
        app.buttons[AccessibilityID.Activity.seeAllWatching].tapWhenReady()
        let grace = app.buttons[AccessibilityID.Activity.friend("grace")]
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))

        grace.press(forDuration: UITimeout.longPress)
        app.buttons["Unfollow @grace"].tapWhenReady()
        app.buttons[AccessibilityID.Members.confirmUnfollow].firstMatch.tapWhenReady()
        XCTAssertTrue(app.element(containing: "Nobody's Watching Right Now").appears(timeout: UITimeout.element))
        app.goBack()
        app.buttons[AccessibilityID.Activity.findFirstPeople].tapWhenReady()
        app.buttons[AccessibilityID.Members.follow("ada")].tapWhenReady()
        app.goBack()

        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testARowOpensItsShow() {
        let app = openActivity(followingAda: true)

        app.element(containing: "Ada Lovelace finished Andor").tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testALongPressOpensTheMembersProfileOrTheirDiaryOfTheShow() {
        let app = openActivity()
        let row = app.element(containing: "Grace Hopper rated Slow Horses")
        XCTAssertTrue(row.appears(timeout: UITimeout.element))

        row.press(forDuration: UITimeout.longPress)
        app.buttons["@grace's Diary of Slow Horses"].tapWhenReady()

        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDiary.screen).appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "4.5").exists)
        app.waitForStillness()
        app.goBack()

        app.element(containing: "Grace Hopper rated Season 1 of Andor").press(forDuration: UITimeout.longPress)
        app.buttons["@grace's Diary of Andor"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Nothing Logged").appears(timeout: UITimeout.element))
        app.waitForStillness()
        app.goBack()

        row.press(forDuration: UITimeout.longPress)
        app.buttons["View @grace's Profile"].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.follow].waitForLabel(containing: "Following"))
    }

    @MainActor
    func testReactingToAFriendsEntryShowsUnderItAndATapOrTheMenuTakesItBack() {
        let app = openActivity(followingAda: true)
        XCTAssertTrue(app.buttons["Fire, 1 reaction"].appears(timeout: UITimeout.element))

        let row = app.element(containing: "Grace Hopper rated Slow Horses")
        app.scroll(toExisting: row)
        row.press(forDuration: UITimeout.longPress)
        app.buttons["Love"].tapWhenReady()

        let mine = app.buttons["Love, 1 reaction, including yours"]
        XCTAssertTrue(mine.appears(timeout: UITimeout.element))
        row.waitForStillness()
        row.press(forDuration: UITimeout.longPress)
        XCTAssertTrue(app.buttons["Remove Reaction"].appears(timeout: UITimeout.element))
        app.buttons["Applause"].tapWhenReady()
        XCTAssertTrue(app.buttons["Applause, 1 reaction, including yours"].appears(timeout: UITimeout.element))
        XCTAssertFalse(mine.exists)

        app.buttons["Applause, 1 reaction, including yours"].tap()
        XCTAssertTrue(app.buttons["Applause, 1 reaction, including yours"].disappears(timeout: UITimeout.element))

        row.waitForStillness()
        row.press(forDuration: UITimeout.longPress)
        app.buttons["Wow"].tapWhenReady()
        let wow = app.buttons["Wow, 1 reaction, including yours"]
        XCTAssertTrue(wow.appears(timeout: UITimeout.element))
        row.waitForStillness()
        row.press(forDuration: UITimeout.longPress)
        app.buttons["Remove Reaction"].tapWhenReady()
        XCTAssertTrue(wow.disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testNewActivityArrivesLive() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.liveActivity])
        XCTAssertTrue(app.element(containing: "Grace Hopper rated Slow Horses").appears(timeout: UITimeout.element))

        XCTAssertTrue(app.element(containing: "Grace Hopper rated Andor").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "New, Grace Hopper rated Andor").exists)
    }

    @MainActor
    func testFollowingNobodyOffersToFindPeople() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.ready)

        app.buttons[AccessibilityID.Activity.findFirstPeople].tapWhenReady()

        XCTAssertTrue(app.anyElement(AccessibilityID.Members.screen).appears(timeout: UITimeout.element))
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
        // The bookmark beside the row has the same name, so the menu is known by what only it offers.
        XCTAssertTrue(app.buttons["Open Show"].appears(timeout: UITimeout.element))
        app.waitForStillness()
        let (first, then) = add.exists ? (add, remove) : (remove, add)
        first.tap()
        XCTAssertTrue(first.disappears(timeout: UITimeout.element))
        // The Undo banner now covers the row's lower half, so the second press goes near its top.
        app.waitForStillness()
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).press(forDuration: UITimeout.longPress)
        XCTAssertTrue(app.buttons["Open Show"].appears(timeout: UITimeout.element))
        XCTAssertTrue(then.appears(timeout: UITimeout.element), "The menu offers the opposite once it's done")
        // iOS 18 drops a tap on a menu that's still opening, or on the page while the menu is still closing.
        app.waitForStillness()
        then.tap()
        XCTAssertTrue(then.disappears(timeout: UITimeout.element))
        app.waitForStillness()

        // The bookmark chip beside the row does the same in one tap.
        let chip = app.buttons[AccessibilityID.Activity.save(ShowID.slowHorses)]
        app.scroll(to: chip)
        // iOS 18 can drop a tap on a chip still settling from the scroll.
        chip.waitForStillness()
        let before = chip.label
        chip.tap()
        XCTAssertTrue(UIWait.until(UITimeout.element) { chip.label != before }, "The chip flips between Add and Remove")
    }
}
