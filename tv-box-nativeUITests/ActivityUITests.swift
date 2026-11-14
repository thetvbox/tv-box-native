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
        XCTAssertTrue(app.element(containing: "Ada Lovelace followed you").exists)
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
        app.buttons[AccessibilityID.Activity.findPeople].tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Members.screen].appears(timeout: UITimeout.element))
    }
}
