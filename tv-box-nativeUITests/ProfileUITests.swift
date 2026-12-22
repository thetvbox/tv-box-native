import XCTest

final class ProfileUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openProfile() -> XCUIApplication {
        UILaunch.profile(scenario: UILaunch.Scenario.watching)
    }

    @MainActor
    private func row(_ app: XCUIApplication, startingWith text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    @MainActor
    func testTheHeaderCountsFollowersAndTappingARatingListsItsShows() {
        let app = openProfile()

        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].label.contains("1 Follower"))
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.following].label.contains("1 Following"))
        let thisYear = String(Calendar.current.component(.year, from: .now))
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Profile.watchTimeTotals].label.hasPrefix(thisYear))
        let bar = app.buttons[AccessibilityID.Profile.ratingBar(4.5)]
        app.scroll(to: bar)
        bar.tap()
        XCTAssertTrue(bar.isSelected)
        app.buttons[AccessibilityID.Profile.ratingShows].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Rated 4.5"].appears(timeout: UITimeout.navigation))
        let andor = row(app, startingWith: "Andor")
        XCTAssertTrue(andor.appears(timeout: UITimeout.element))
        XCTAssertFalse(row(app, startingWith: "Severance").exists)
        andor.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheProfileShowsTheLastFewDaysOfTheDiaryAndItsShelves() {
        let app = openProfile()

        let bear = row(app, startingWith: "The Bear, Watched")
        app.scroll(to: bear)
        bear.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let newList = app.buttons[AccessibilityID.Profile.newListCard]
        app.scroll(to: newList)
        newList.tap()
        XCTAssertTrue(app.alerts["New List"].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheDiarySaysWhatWasWatchedInFullWords() {
        let app = openProfile()
        app.showSection("Diary")

        let bear = row(app, startingWith: "The Bear, Watched Season 1, Episodes 1 to 3")
        app.scroll(to: bear)
        bear.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testTheDiaryTellsOneNamedEpisodeFromAFewScatteredOnes() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        app.markNextFromHome(app.buttons[AccessibilityID.Home.card(ShowID.bear)], "S1, E4")
        XCTAssertTrue(app.element(containing: "Marked The Bear S1 E4 watched").appears(timeout: UITimeout.element))
        app.openShow("Shōgun")
        for number in [1, 3] {
            let episode = app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: number)]
            // A watched episode moves the page to the next one, so the scroll waits for that to settle first.
            app.waitForStillness()
            app.scroll(clearOfTabBar: episode)
            episode.waitForStillness()
            episode.tap()
            XCTAssertTrue(episode.waitForValue("Watched"))
        }

        app.openTab("Profile")
        app.showSection("Diary")

        app.scroll(to: row(app, startingWith: "The Bear, Watched Season 1, Episode 4, Dogs"))
        app.scroll(to: row(app, startingWith: "Shōgun, Watched Season 1, Episodes 1 and 3"))
    }

    @MainActor
    func testTheStatCardsOpenFinishedAndRatingsAndAFailedRefreshKeepsTheProfile() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.failArguments(Fault.profile, after: 1))

        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Finished,")).firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Finished"].appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.historyOrder].exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Shows Rated,")).firstMatch.tapWhenReady()
        XCTAssertTrue(app.navigationBars["Ratings"].appears(timeout: UITimeout.navigation))
        app.scroll(to: row(app, startingWith: "Severance"))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].appears(timeout: UITimeout.navigation))
        app.pullToRefresh()
        XCTAssertTrue(app.element(containing: "You appear to be offline").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].exists)
    }

    @MainActor
    func testHistoryFiltersCanNarrowToNothingAndBeCleared() {
        let app = openProfile()
        app.showSection("Finished")
        app.scroll(to: row(app, startingWith: "Andor"))

        app.buttons[AccessibilityID.Profile.historyFilter].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Rated,")).firstMatch.tapWhenReady()
        app.buttons["Not Rated"].tapWhenReady()
        app.buttons[AccessibilityID.Profile.filterDone].tap()

        let clear = app.buttons[AccessibilityID.Profile.clearFilters]
        app.scroll(to: clear)
        clear.tap()
        app.scroll(to: row(app, startingWith: "Andor"))
    }

    @MainActor
    func testRemovingAShowFromTheWatchlistCanBeUndone() {
        let app = openProfile()
        app.showSection("Watchlist")
        let slowHorses = row(app, startingWith: "Slow Horses")
        app.scroll(to: slowHorses)

        slowHorses.swipeLeft()
        app.tapSwipeAction("Remove")
        XCTAssertTrue(slowHorses.disappears(timeout: UITimeout.element))

        app.tapUndo()
        XCTAssertTrue(slowHorses.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testANewListIsNamedInAnAlertAndStartsEmpty() {
        let app = openProfile()
        app.showSection("Lists")

        app.buttons[AccessibilityID.Profile.newList].tapWhenReady()
        let alert = app.alerts["New List"]
        alert.textFields.firstMatch.tapAndType("Comfort Shows")
        alert.buttons["Create"].tap()
        let list = row(app, startingWith: "Comfort Shows")
        XCTAssertTrue(list.appears(timeout: UITimeout.element))
        list.tap()

        XCTAssertTrue(app.element(containing: "No Shows Yet").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testFollowersOpenOnTheirOwnPage() {
        let app = openProfile()

        app.buttons[AccessibilityID.Profile.followers].tap()
        XCTAssertTrue(app.navigationBars["Followers"].appears(timeout: UITimeout.navigation))
        let ada = app.element(containing: "Ada Lovelace")
        XCTAssertTrue(ada.appears(timeout: UITimeout.element))

        ada.tap()
        app.showSection("Lists")
        let list = row(app, startingWith: "Space and Spies")
        app.scroll(to: list)
        list.tap()
        XCTAssertTrue(app.element(containing: "Andor").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testFollowingAMemberCountsOnTheProfile() {
        let app = openProfile()
        app.buttons[AccessibilityID.Profile.members].tap()

        let linus = app.buttons[AccessibilityID.Members.follow("linus")]
        linus.tapWhenReady()
        XCTAssertTrue(linus.waitForLabel(containing: "Following"))

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.following].waitForLabel(containing: "2 Following"))
    }

    @MainActor
    func testMembersAreSearchable() {
        let app = openProfile()
        app.buttons[AccessibilityID.Profile.members].tap()
        XCTAssertTrue(app.element(containing: "Grace Hopper").appears(timeout: UITimeout.element))

        let search = app.searchFields.firstMatch
        search.tapAndType("ada")

        XCTAssertTrue(app.element(containing: "Ada Lovelace").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Grace Hopper").disappears(timeout: UITimeout.element))
    }
}
