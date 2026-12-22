import XCTest

extension ScreenTourUITests {
    /// Home, a show, and its sheets, where every name is as long as real ones get.
    @MainActor
    func testLongNamesOnHomeAndShow() {
        let app = launch(UILaunch.Scenario.watching, [UILaunch.longNamesArgument, UILaunch.airingArgument])
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        capture(app, "60-long-home")
        let seeAll = app.buttons[AccessibilityID.Home.watchlistSeeAll]
        app.scroll(to: seeAll)
        app.swipeUp(velocity: .slow)
        capture(app, "61-long-home-lists")
        app.buttons[AccessibilityID.Notifications.bell].firstMatch.tapWhenReady()
        XCTAssertTrue(app.navigationBars["Notifications"].appears())
        capture(app, "62-long-notifications")
        app.buttons["Close"].tap()

        // The show opens scrolled to its next episode, so the rest of the page is above it.
        let card = app.buttons[AccessibilityID.Home.card(ShowID.bear)]
        app.scroll(to: card, up: false, limit: UITimeout.longPageSwipes)
        app.swipeDown(velocity: .fast)
        card.tapWhenReady()
        let details = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 1, number: 4)]
        XCTAssertTrue(details.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        capture(app, "63-long-show-episodes")
        // The capture's audit tries larger text, which can leave the list scrolled elsewhere.
        app.scroll(to: details, limit: UITimeout.longPageSwipes)
        details.tap()
        XCTAssertTrue(app.element(containing: "Watched by the Group").appears())
        capture(app, "64-long-episode-sheet")
        app.buttons["Close"].tap()
        app.scroll(to: app.buttons[AccessibilityID.ShowDetail.nextUp], up: false, limit: UITimeout.longPageSwipes)
        capture(app, "65-long-show-progress")
        app.scroll(to: app.buttons[AccessibilityID.ShowDetail.lists], up: false, limit: UITimeout.longPageSwipes)
        capture(app, "66-long-show")
        app.scroll(to: app.buttons[AccessibilityID.ShowDetail.lists], up: false, limit: UITimeout.longPageSwipes)
        app.buttons[AccessibilityID.ShowDetail.lists].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.newList].appears())
        capture(app, "67-long-list-picker")
    }

    @MainActor
    func testLongNamesInSearchAndActivity() {
        let app = launch(UILaunch.Scenario.watching, [UILaunch.longNamesArgument, UILaunch.intelligenceArgument])
        app.waitForHome()
        app.openSearch()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.picks).buttons.firstMatch.appears())
        capture(app, "68-long-search")
        app.buttons[AccessibilityID.Search.tunePicks].tapWhenReady()
        capture(app, "68b-long-tune")
        app.navigationBars["Tune Picks"].buttons["Done"].tap()
        app.searchField().tapAndType("rings")
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears())
        capture(app, "69-long-search-results")

        let feed = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.longNamesArgument] + style)
        capture(feed, "70-long-activity")
        feed.buttons["Everyone"].tapWhenReady()
        capture(feed, "71-long-activity-everyone")
        feed.swipeUp(velocity: .slow)
        capture(feed, "72-long-activity-more")
    }

    @MainActor
    func testLongNamesOnProfiles() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.longNamesArgument] + style)
        capture(app, "73-long-profile")
        app.scroll(to: app.buttons[AccessibilityID.Profile.library("dropped")], limit: UITimeout.longPageSwipes)
        capture(app, "74-long-profile-shelves")
        app.showSection("Ratings", up: false)
        capture(app, "75-long-ratings")
        back(app)
        app.showSection("Diary", up: false)
        capture(app, "76-long-diary")
        back(app)
        app.openProfileList("Weekend Binges")
        XCTAssertTrue(app.buttons[AccessibilityID.ListDetail.share].appears())
        capture(app, "77-long-list")
        app.chooseFromOverflowMenu("Reorder Shows")
        XCTAssertTrue(app.anyElement(AccessibilityID.ListDetail.reorderSheet).appears())
        capture(app, "78-long-list-reorder")
    }

    @MainActor
    func testLongNamesOfMembers() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.longNamesArgument] + style)
        app.buttons[AccessibilityID.Profile.members].tapWhenReady()
        let ada = app.element(containing: "Ada-Alexandria")
        XCTAssertTrue(ada.appears())
        capture(app, "79-long-members")
        ada.tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears())
        capture(app, "80-long-member-profile")
        app.buttons[AccessibilityID.MemberProfile.compare].tap()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Compare.match].appears(timeout: UITimeout.navigation))
        capture(app, "81-long-compare")
        app.swipeUp(velocity: .slow)
        capture(app, "82-long-compare-more")
        back(app)
        app.showSection("Diary")
        let andor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch
        app.scroll(to: andor)
        andor.tap()
        XCTAssertTrue(app.element(containing: "Rewatched").appears())
        capture(app, "83-long-show-diary")
    }

    @MainActor
    func testLongNamesInYearInReview() {
        let app = UILaunch.recap(extraArguments: [UILaunch.longNamesArgument] + style)
        let sharing = app.recapPage("sharing")
        for page in 84..<(84 + UITimeout.swipes) where !sharing.exists {
            turnPage(app)
            capture(app, "\(page)-long-recap")
        }
    }
}
