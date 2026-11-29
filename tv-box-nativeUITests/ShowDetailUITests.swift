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
        app.scroll(to: episode)
        return episode
    }

    @MainActor
    func testUpNextScrollsToTheNextEpisodeToWatch() {
        let app = launchOnSeverance()
        episode(app, 1).tap()
        let nextUp = app.buttons.matching(
            NSPredicate(
                format: "identifier == %@ AND label BEGINSWITH %@",
                AccessibilityID.ShowDetail.nextUp,
                "Up Next, Season 1, Episode 2"
            )
        ).firstMatch
        app.scroll(to: nextUp, up: false)
        XCTAssertTrue(nextUp.appears(timeout: UITimeout.element))

        nextUp.tap()

        let second = app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 2)]
        XCTAssertTrue(second.appears(timeout: UITimeout.element))
        XCTAssertTrue(second.isHittable)
    }

    @MainActor
    func testTickingAnEpisodeMarksItWatchedAndStartsTheShow() {
        let app = launchOnSeverance()
        let first = episode(app, 1)

        first.tap()
        XCTAssertTrue(first.waitForValue("Watched"))
        XCTAssertTrue(progress(app, reads: "1 of 19 watched · 18 to go"))
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.nowWatching].isSelected)

        episode(app, 1).tap()
        XCTAssertTrue(progress(app, reads: "0 of 19 episodes watched"))
    }

    @MainActor
    func testMarkWatchedUpToHereMarksTheEarlierEpisodesWithAnUndo() {
        let app = launchOnSeverance()

        episode(app, 3).press(forDuration: UITimeout.longPress)
        app.buttons["Mark Watched Up to Here"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Marked 3 episodes watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 2)].waitForValue("Watched"))

        app.buttons[AccessibilityID.Undo.button].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 2)].waitForValue("Not watched"))
        XCTAssertTrue(progress(app, reads: "0 of 19 episodes watched"))
    }

    @MainActor
    func testMarkAllWatchedSkipsTheEpisodeStillToAir() {
        let app = launchOnSeverance()
        let markAll = app.buttons[AccessibilityID.ShowDetail.markAll]
        app.scroll(to: markAll)

        markAll.tap()
        app.buttons["Today"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Marked 18 episodes watched").appears(timeout: UITimeout.element))
        XCTAssertTrue(progress(app, reads: "18 of 19 watched · 1 to go"))
    }

    @MainActor
    func testTheSeasonPickerShowsTheOtherSeasonsEpisodes() {
        let app = launchOnSeverance()

        let picker = app.buttons[AccessibilityID.ShowDetail.seasonPicker]
        app.scroll(to: picker)
        picker.tap()
        app.buttons["Season 2"].tapWhenReady()
        XCTAssertTrue(episode(app, season: 2, 1).isEnabled)
        let finale = app.buttons[AccessibilityID.ShowDetail.episode(season: 2, number: 10)]
        app.scroll(toExisting: finale)
        XCTAssertFalse(finale.isEnabled)
    }

    @MainActor
    func testTheWatchlistTogglesAndRemovingCanBeUndone() {
        let app = launchOnSeverance()
        let watchlist = app.buttons[AccessibilityID.ShowDetail.watchlist]

        watchlist.tapWhenReady()
        XCTAssertTrue(watchlist.waits(for: \.label, toBe: "On Watchlist", timeout: UITimeout.element))
        watchlist.tap()
        XCTAssertTrue(watchlist.waits(for: \.label, toBe: "Watchlist", timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Removed from Watchlist").exists)

        app.buttons[AccessibilityID.Undo.button].tapWhenReady()
        XCTAssertTrue(watchlist.waits(for: \.label, toBe: "On Watchlist", timeout: UITimeout.element))
    }

    @MainActor
    func testTappingTheStarsRatesTheShowAndTappingTheSameRatingClearsIt() {
        let app = launchOnSeverance()
        let rating = app.descendants(matching: .any)[AccessibilityID.ShowDetail.rating]
        app.scroll(to: rating)

        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()
        XCTAssertTrue(rating.waitForValue("5 of 5 stars"))
        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.5)).tap()
        XCTAssertTrue(rating.waitForValue("2.5 of 5 stars"))
        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.5)).tap()
        XCTAssertTrue(rating.waitForValue("Not rated"))
    }

    @MainActor
    func testPickingWhereItStreamsSetsItForTheGroupUntilTMDBsAnswerIsBack() {
        let app = launchOnSeverance()
        let change = app.buttons[AccessibilityID.ShowDetail.streaming]
        app.scroll(to: change)
        let watch = app.buttons[AccessibilityID.ShowDetail.watchOn]
        XCTAssertTrue(watch.label.contains("Apple TV"), "TMDB's service opens in its app")

        change.tap()
        XCTAssertTrue(app.navigationBars["Where to Watch"].appears(timeout: UITimeout.navigation))
        let services = app.searchFields.firstMatch
        services.tapAndType("Fleabag")
        XCTAssertTrue(app.element(containing: "No Results").appears(timeout: UITimeout.element))
        // Searching dismisses the keyboard, whose suggestions can also offer "Netflix".
        services.clearAndTypeText("Net\n")
        app.collectionViews.buttons["Netflix"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Streaming on Netflix").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Set by your group").exists)
        change.tap()
        app.buttons["Use TMDB's Answer"].tapWhenReady()

        XCTAssertTrue(watch.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testANewListStartsWithTheShowOnIt() {
        let app = launchOnSeverance()

        app.buttons[AccessibilityID.ShowDetail.lists].tapWhenReady()
        app.buttons[AccessibilityID.ShowDetail.newList].tapWhenReady()
        app.alerts.textFields.firstMatch.tapAndType("Favorites")
        app.buttons["Create"].tap()
        let list = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Favorites")).firstMatch
        XCTAssertTrue(list.appears(timeout: UITimeout.element))
        XCTAssertTrue(list.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))

        list.tap()
        XCTAssertTrue(list.waits(for: \.isSelected, toBe: false, timeout: UITimeout.element))
    }

    @MainActor
    func testASeasonTheStreamerSplitsShowsAsTwoSeasons() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSearch()
        app.searchField().tapAndType("Slow Horses")
        let results = app.otherElements[AccessibilityID.Search.results]
        // TVmaze lists Slow Horses' six-episode first season as two seasons of three.
        results.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Slow Horses")).firstMatch.tapWhenReady()

        let picker = app.buttons[AccessibilityID.ShowDetail.seasonPicker]
        app.scroll(to: picker)
        picker.tap()
        app.buttons["Season 2"].tapWhenReady()

        XCTAssertTrue(episode(app, season: 2, 1).appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Visiting Hours").exists)
    }
}
