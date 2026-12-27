import XCTest

/// Every name as long as real ones get, at the largest ordinary text size: nothing on screen may end in a "…" the app didn't write.
final class LongNamesUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = true
    }

    private var arguments: [String] {
        [UILaunch.longNamesArgument] + UILaunch.largerTextArguments
    }

    @MainActor
    func testHomeAndAShowFitLongNames() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        try assertNothingCutOff(app)

        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        XCTAssertTrue(app.showLead.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        try assertNothingCutOff(app)
        let next = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 1, number: 4)]
        app.scroll(to: next, limit: UITimeout.longPageSwipes)
        try assertNothingCutOff(app)
        next.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.episodeMark].appears())
        try assertNothingCutOff(app)
    }

    @MainActor
    func testTheEpisodeButtonsFitAtTheUsualTextSize() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.longNamesArgument])
        app.waitForHome()
        app.waitForHomeTile(ShowID.bear)
        try assertNothingCutOff(app)
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        XCTAssertTrue(app.showLead.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        app.showLead.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.episodeMark].appears())
        try assertNothingCutOff(app)
    }

    @MainActor
    func testActivityAndProfilesFitLongNames() throws {
        let feed = UILaunch.activity(
            scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.friends, UITestArgument.requests] + arguments
        )
        XCTAssertTrue(feed.buttons[AccessibilityID.Members.requests].appears(timeout: UITimeout.element))
        try assertNothingCutOff(feed)
        feed.buttons[AccessibilityID.Members.requests].tap()
        XCTAssertTrue(feed.anyElement(AccessibilityID.Members.requestsScreen).appears(timeout: UITimeout.element))
        try assertNothingCutOff(feed)
        feed.goBack()

        feed.openTab("Profile")
        XCTAssertTrue(feed.buttons[AccessibilityID.Profile.followers].appears(timeout: UITimeout.element))
        try assertNothingCutOff(feed)
        feed.openProfileList("Weekend Binges")
        XCTAssertTrue(feed.buttons[AccessibilityID.ListDetail.share].appears())
        try assertNothingCutOff(feed)
    }
}
