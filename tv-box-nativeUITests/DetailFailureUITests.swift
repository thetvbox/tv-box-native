import XCTest

final class DetailFailureUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAMembersProfileAndTheirDiaryRetryAfterAFailedLoad() {
        let app = UILaunch.failing(Fault.adasProfile, Fault.showDiary, times: 2)
        app.waitForHome()
        app.openTab("Profile")
        app.buttons[AccessibilityID.Profile.members].tapWhenReady()

        app.element(containing: "Ada Lovelace").tapWhenReady()
        app.retry(AccessibilityID.MemberProfile.retry)
        app.showSection("Diary")
        let andor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch
        app.scroll(to: andor)
        andor.tap()
        app.retry(AccessibilityID.ShowDiary.retry)

        XCTAssertTrue(app.element(mentioning: "12 Episodes").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAListDeletedOnAnotherDeviceSaysItIsGone() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.goneArgument, Fault.listDetail])
        app.waitForHome()

        app.openHomeList("Weekend Binges")

        XCTAssertTrue(app.element(containing: "List Not Found").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAListRetriesAfterAFailedLoad() {
        let app = UILaunch.failing(Fault.listDetail, times: 2)
        app.waitForHome()

        app.openHomeList("Weekend Binges")
        app.retry(AccessibilityID.ListDetail.retry)

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ListDetail.screen].appears(timeout: UITimeout.element))
    }

    // Search's front page fills a shelf for each of the top four services before anyone browses, so browsing fails after those.
    @MainActor
    func testSearchRetriesTrendingResultsAndBrowsing() {
        let shelves = 4
        let browseFails = UILaunch.failArguments(Fault.browse, after: shelves)
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.watching,
            extraArguments: [UILaunch.failArgument, Fault.trending, UILaunch.failArgument, Fault.search] + browseFails
        )
        app.waitForHome()

        app.openTab("Search")
        app.retry(AccessibilityID.Search.retry)
        app.searchField().tapAndType("bear")
        app.retry(AccessibilityID.Search.retry)
        XCTAssertTrue(app.otherElements[AccessibilityID.Search.results].appears(timeout: UITimeout.element))
        app.searchField().clearAndTypeText("")
        app.buttons["Hulu"].tapWhenReady()
        app.retry(AccessibilityID.Search.retry)

        XCTAssertTrue(app.otherElements[AccessibilityID.Search.browse].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAShowAndItsSeasonRetryAfterAFailedLoad() {
        let app = UILaunch.failing(Fault.andor, Fault.andorSeason, times: 2)
        app.waitForHome()
        app.openSearch()

        app.searchField().tapAndType("Andor")
        app.otherElements[AccessibilityID.Search.results].buttons.firstMatch.tapWhenReady()
        app.retry(AccessibilityID.ShowDetail.retry)
        let season = app.buttons[AccessibilityID.ShowDetail.retrySeason]
        app.scroll(to: season)
        app.retry(AccessibilityID.ShowDetail.retrySeason)

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 1)].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testNotificationsRetryAfterAFailedLoad() {
        let app = UILaunch.failing(Fault.notifications)
        app.waitForHome()

        app.buttons[AccessibilityID.Notifications.bell].firstMatch.tapWhenReady()
        app.retry(AccessibilityID.Notifications.retry)

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Notifications.list].appears(timeout: UITimeout.element))
    }
}
