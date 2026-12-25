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

    @MainActor
    func testSearchRetriesTrendingResultsAndBrowsing() {
        // Twice, since slow typing can search for half the word first.
        let app = UILaunch.failing(Fault.trending, Fault.search, Fault.browse, times: 2)
        app.waitForHome()

        app.openTab("Search")
        app.scroll(to: app.buttons[AccessibilityID.Search.retry], limit: UITimeout.longPageSwipes)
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
        // Search's charts and picks read the show too, so it fails more times than its page alone would ask.
        let app = UILaunch.failing(Fault.andor, Fault.andorSeason, times: UITimeout.retries)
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
