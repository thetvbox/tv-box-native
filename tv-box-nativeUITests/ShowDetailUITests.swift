import XCTest

final class ShowDetailUITests: XCTestCase {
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
    private func progress(_ app: XCUIApplication, reads text: String) -> Bool {
        let progress = app.staticTexts[AccessibilityID.ShowDetail.progress]
        app.scroll(to: progress, up: false)
        return progress.waits(for: \.label, toBe: text, timeout: UITimeout.element)
    }

    @MainActor
    private func episode(_ app: XCUIApplication, season: Int = 1, _ number: Int) -> XCUIElement {
        let episode = app.buttons[AccessibilityID.ShowDetail.episode(season: season, number: number)]
        app.scroll(clearOfTabBar: episode)
        return episode
    }

    @MainActor
    func testTickingAnEpisodeMarksItWatchedAndStartsTheShow() {
        let app = launchOnSeverance()
        let first = episode(app, 1)

        first.tap()
        XCTAssertTrue(first.waitForValue("Watched"))
        XCTAssertTrue(progress(app, reads: "1 of 19 watched"))
        // Offered only once the show has started.
        app.chooseFromOverflowMenu("Remove from Continue Watching")

        episode(app, 1).tap()
        XCTAssertTrue(progress(app, reads: "0 of 19 watched"))
    }

    @MainActor
    func testMarkWatchedUpToHereMarksTheEarlierEpisodesWithAnUndo() {
        let app = launchOnSeverance()

        episode(app, 3).press(forDuration: UITimeout.longPress)
        app.buttons["Mark Watched Up to Here"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Marked 3 episodes watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 2)].waitForValue("Watched"))

        app.tapUndo()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 2)].waitForValue("Not watched"))
        XCTAssertTrue(progress(app, reads: "0 of 19 watched"))
    }

    @MainActor
    func testMarkAllWatchedSkipsTheEpisodeStillToAir() {
        let app = launchOnSeverance()
        app.chooseFromOverflowMenu("Mark All Watched")
        app.buttons["Today"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Marked 18 episodes watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(progress(app, reads: "18 of 19 watched"))
    }

    @MainActor
    func testAnotherSeasonShowsItsEpisodes() {
        let app = launchOnSeverance()

        let second = app.buttons[AccessibilityID.ShowDetail.seasonProgress(2)]
        app.scroll(clearOfTabBar: second)
        XCTAssertTrue(second.label.contains("0 of 10 watched"))
        second.tap()
        XCTAssertTrue(second.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        XCTAssertTrue(episode(app, season: 2, 1).isEnabled)
        let finale = app.buttons[AccessibilityID.ShowDetail.episode(season: 2, number: 10)]
        app.scroll(toExisting: finale)
        XCTAssertFalse(finale.isEnabled)
    }

    @MainActor
    func testStartWatchingLeadsANewShowThenBecomesWatchAndCanBeUndone() {
        let app = launchOnSeverance()
        let start = app.buttons[AccessibilityID.ShowDetail.start], watchlist = app.buttons[AccessibilityID.ShowDetail.watchlist]
        XCTAssertTrue(start.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.showLead.waitForLabel(containing: "Start Here, Season 1, Episode 1"))
        XCTAssertEqual(app.buttons[AccessibilityID.ShowDetail.watchOn].label, "Watch on Apple TV")
        watchlist.tap()
        XCTAssertTrue(watchlist.waits(for: \.label, toBe: "On Watchlist", timeout: UITimeout.element))
        watchlist.tap()
        XCTAssertTrue(watchlist.waits(for: \.label, toBe: "Add to Watchlist", timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Removed from Watchlist").exists)
        app.tapUndo()
        XCTAssertTrue(watchlist.waits(for: \.label, toBe: "On Watchlist", timeout: UITimeout.element))

        start.tap()
        XCTAssertTrue(start.disappears(timeout: UITimeout.element))
        XCTAssertTrue(app.showLead.waitForLabel(containing: "Up Next, Season 1, Episode 1"))
        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDetail.markNextUp).exists)
        XCTAssertTrue(app.element(containing: "Added Severance to Continue Watching").exists)
        app.tapUndo()
        XCTAssertTrue(start.appears(timeout: UITimeout.element))
        XCTAssertTrue(watchlist.waits(for: \.label, toBe: "On Watchlist", timeout: UITimeout.element))

        start.tap()
        XCTAssertTrue(start.disappears(timeout: UITimeout.element))
        app.openTab("Home")
        XCTAssertTrue(app.buttons[AccessibilityID.Home.card(ShowID.severance)].waitForLabel(containing: "Season 1, Episode 1"))
    }

    @MainActor
    func testPickingWhereItStreamsSetsItForTheGroupUntilTMDBsAnswerIsBack() {
        let app = launchOnSeverance()
        let watch = app.buttons[AccessibilityID.ShowDetail.watchOn]
        XCTAssertTrue(watch.waitForLabel(containing: "Apple TV"), "TMDB's service opens in its app")

        app.openShowServices()
        let services = app.searchFields.firstMatch
        services.tapAndType("Fleabag")
        XCTAssertTrue(app.element(containing: "No Results").appears(timeout: UITimeout.element))
        // Searching dismisses the keyboard, whose suggestions can also offer "Netflix".
        services.clearAndTypeText("Net\n")
        app.collectionViews.buttons["Netflix"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "On Netflix").appears(timeout: UITimeout.element))
        app.openShowServices()
        app.buttons[AccessibilityID.Choice.service("Hulu")].tapWhenReady()
        XCTAssertTrue(app.element(containing: "On Hulu").appears(timeout: UITimeout.element))
        app.openShowServices()
        app.buttons["Use TMDB's Answer"].tapWhenReady()

        XCTAssertTrue(watch.waitForLabel(containing: "Apple TV"))
    }

    @MainActor
    func testWatchWaitsForALinkStillOnItsWay() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UILaunch.slowArgument, Fault.watchLinks])
        app.waitForHome()
        app.openShow()

        app.buttons[AccessibilityID.ShowDetail.watchOn].tapWhenReady()

        XCTAssertTrue(app.wait(for: .runningBackground, timeout: UITimeout.element), "The service opens once its link arrives")
    }

    @MainActor
    func testAShowThatStreamsNowhereAsksWhereItDoes() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UILaunch.slowArgument, Fault.whereOriginsStreams])
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("Origins")
        app.otherElements[AccessibilityID.Search.results].buttons.firstMatch.tapWhenReady()

        let service = app.buttons[AccessibilityID.ShowDetail.streaming]
        XCTAssertTrue(service.waitForLabel(containing: "Set Service"))
        service.tap()

        XCTAssertTrue(app.navigationBars["Where to Watch"].appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testANewListStartsWithTheShowOnItAndTheStarsRateItOrClearIt() {
        let app = launchOnSeverance()

        app.openShowLists()
        app.buttons[AccessibilityID.ShowDetail.newList].tap()
        app.alerts.textFields.firstMatch.tapAndType("Favorites")
        app.buttons["Create"].tap()
        let list = app.button(startingWith: "Favorites")
        XCTAssertTrue(list.appears(timeout: UITimeout.element))
        XCTAssertTrue(list.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))

        list.tap()
        XCTAssertTrue(list.waits(for: \.isSelected, toBe: false, timeout: UITimeout.element))
        app.buttons["Close"].tap()

        let rating = app.anyElement(AccessibilityID.ShowDetail.rating)
        app.scroll(to: rating)
        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()
        XCTAssertTrue(rating.waitForValue("5 of 5 stars"))
        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.5)).tap()
        XCTAssertTrue(rating.waitForValue("2.5 of 5 stars"))
        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.5)).tap()
        XCTAssertTrue(rating.waitForValue("Not rated"))
    }

    @MainActor
    func testASeasonTheStreamerSplitsShowsAsTwoSeasons() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("Slow Horses")
        let results = app.otherElements[AccessibilityID.Search.results]
        // TVmaze lists Slow Horses' six-episode first season as two seasons of three.
        results.button(containing: "Slow Horses").tapWhenReady()

        let second = app.buttons[AccessibilityID.ShowDetail.seasonProgress(2)]
        app.scroll(clearOfTabBar: second)
        second.tap()

        XCTAssertTrue(episode(app, season: 2, 1).appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Visiting Hours").exists)
    }
}
