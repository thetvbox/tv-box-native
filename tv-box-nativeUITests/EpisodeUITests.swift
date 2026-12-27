import XCTest

final class EpisodeUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchOnSeverance() -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        return app
    }

    @MainActor
    private func episode(_ app: XCUIApplication, _ number: Int) -> XCUIElement {
        let episode = app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: number)]
        app.scroll(to: episode)
        return episode
    }

    @MainActor
    private func choose(_ action: String, on episode: XCUIElement, in app: XCUIApplication) {
        episode.press(forDuration: UITimeout.longPress)
        app.buttons[action].tapWhenReady()
    }

    @MainActor
    func testTheEpisodeMenuMarksAnEpisodeTodayOnADayOrWithNoDateAndUnmarksIt() {
        let app = launchOnSeverance()
        let first = episode(app, 1)

        choose("Mark Watched", on: first, in: app)
        XCTAssertTrue(first.waitForValue("Watched"))
        choose("Mark Unwatched", on: first, in: app)
        XCTAssertTrue(first.waitForValue("Not watched"))
        choose("Watched, Date Unknown", on: first, in: app)
        XCTAssertTrue(first.waitForValue("Watched"))
        choose("Mark Unwatched", on: first, in: app)
        choose("Watched On…", on: first, in: app)
        app.buttons[AccessibilityID.WatchDate.save].tapWhenReady()

        XCTAssertTrue(first.waitForValue("Watched"))
    }

    @MainActor
    func testSwipingAnEpisodeMarksItOrEveryEpisodeUpToIt() {
        let app = launchOnSeverance()
        let second = episode(app, 2)

        app.cells.containing(.button, identifier: second.identifier).firstMatch.swipeRight()
        app.buttons["Watched"].tapWhenReady()
        XCTAssertTrue(second.waitForValue("Watched"))
        let fourth = episode(app, 4)
        app.cells.containing(.button, identifier: fourth.identifier).firstMatch.swipeLeft()
        app.tapSwipeAction("Up to Here")

        XCTAssertTrue(app.element(containing: "Marked 3 episodes watched").appears(timeout: UITimeout.element))
        let first = app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 1)]
        app.scroll(to: first, up: false)
        XCTAssertTrue(first.waitForValue("Watched"))
    }

    @MainActor
    func testAnEpisodesPageMarksItWatchedAndShowsWhoElseWatchedIt() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.friends])
        app.waitForHome()
        app.openShow("Shōgun")
        let details = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 1, number: 1)]
        app.scroll(to: details)
        details.tap()

        let sheet = app.anyElement(AccessibilityID.ShowDetail.episodeSheet)
        XCTAssertTrue(sheet.appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "@ada").appears(timeout: UITimeout.element))
        let mark = app.buttons[AccessibilityID.ShowDetail.episodeMark]
        let marked = mark.label == "Mark Watched" ? "Unmark" : "Mark Watched"
        mark.tap()
        XCTAssertTrue(mark.waits(for: \.label, toBe: marked, timeout: UITimeout.element))
        app.buttons["Close"].tap()

        XCTAssertTrue(sheet.disappears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testAHiddenSpoilerKeepsItsNameBackUntilItsPageOrItsMenuRevealsIt() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UITestArgument.hideSpoilers])
        app.waitForHome()
        app.openShow()
        let third = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 1, number: 3)]
        app.scroll(to: third)
        XCTAssertTrue(third.label.contains("Episode name hidden to avoid spoilers"))

        third.tap()

        let reveal = app.buttons[AccessibilityID.ShowDetail.revealSynopsis]
        XCTAssertTrue(reveal.appears(timeout: UITimeout.navigation))
        reveal.tap()
        XCTAssertTrue(reveal.disappears(timeout: UITimeout.element))
        app.buttons["Close"].tap()
        XCTAssertTrue(UIWait.until(UITimeout.element) { !third.label.contains("hidden") })

        let fourth = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 1, number: 4)]
        app.scroll(to: fourth)
        XCTAssertTrue(fourth.label.contains("hidden"))
        fourth.press(forDuration: UITimeout.longPress)
        app.buttons["Show Spoilers"].tapWhenReady()
        XCTAssertTrue(UIWait.until(UITimeout.element) { !fourth.label.contains("hidden") })
    }

    @MainActor
    func testASeasonIsRatedBySlidingClearedAndMarkedThenUnmarked() {
        let app = launchOnSeverance()
        let rating = app.anyElement(AccessibilityID.ShowDetail.seasonRating)
        app.scroll(to: rating)

        let start = rating.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: rating.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.5)))
        XCTAssertTrue(rating.waitForValue("4 of 5 stars"))
        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.5)).tap()
        XCTAssertTrue(rating.waitForValue("Not rated"))
        let season = app.anyElement(AccessibilityID.ShowDetail.seasonMenu)
        app.tapMenu(season)
        XCTAssertTrue(episode(app, 9).waitForValue("Watched"))
        app.tapMenu(season, up: false)
        app.buttons["Unmark Season"].tapWhenReady()

        XCTAssertTrue(episode(app, 9).waitForValue("Not watched"))
    }
}
