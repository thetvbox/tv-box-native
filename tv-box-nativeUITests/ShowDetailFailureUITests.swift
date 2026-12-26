import XCTest

final class ShowDetailFailureUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchOnSeverance(failing calls: String..., scenario: String = UILaunch.Scenario.watching) -> XCUIApplication {
        let app = UILaunch.app(scenario: scenario, extraArguments: calls.flatMap { [UILaunch.failArgument, $0] })
        app.waitForHome()
        app.openShow()
        return app
    }

    @MainActor
    func testProgressThatFailsToLoadSaysSoWhileTheRestShowsAndRetries() {
        let app = launchOnSeverance(failing: Fault.showProgress, scenario: UILaunch.Scenario.ready)

        app.retry(AccessibilityID.ShowDetail.retryParts)

        // Progress sits over the episodes, below the first screen of the page.
        app.scroll(toExisting: app.staticTexts[AccessibilityID.ShowDetail.progress])
        XCTAssertTrue(app.staticTexts[AccessibilityID.ShowDetail.progress].exists)
    }

    @MainActor
    func testANextEpisodeThatFailsToLoadRetriesFromItsCard() {
        // Home reads the season first, so it fails more times than the page alone would ask.
        let app = UILaunch.failing(Fault.season(of: ShowID.bear), times: UITimeout.retries * 2)
        let bear = app.buttons[AccessibilityID.Home.card(ShowID.bear)]
        XCTAssertTrue(bear.waitForLabel(containing: "Couldn't load its episodes"))
        bear.tap()

        app.retry(AccessibilityID.ShowDetail.retryNextUp)

        XCTAssertTrue(app.showLead.waitForLabel(containing: "Up Next, Season 1, Episode 4"))
    }

    @MainActor
    func testTheServiceAndListSheetsSayWhyTheyCouldNotLoadAndRetry() {
        let app = launchOnSeverance(failing: Fault.services, Fault.services, Fault.listMembership)

        app.openShowServices()
        app.retry(AccessibilityID.ShowDetail.retryProviders)
        XCTAssertTrue(app.buttons["Netflix"].appears(timeout: UITimeout.element))
        app.buttons["Close"].tap()
        app.chooseFromOverflowMenu("Add to List…")
        app.retry(AccessibilityID.ShowDetail.retryLists)

        XCTAssertTrue(app.button(startingWith: "Weekend Binges").exists)
    }

    @MainActor
    func testAServiceListThatComesBackEmptySaysSo() {
        // Search's front page reads the list first, then the picker.
        let empty = [UILaunch.goneArgument, Fault.services, UILaunch.goneArgument, Fault.services]
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: empty)
        app.waitForHome()
        app.openShow()

        app.openShowServices()

        XCTAssertTrue(app.element(containing: "No Services Listed").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testWhoElseWatchedAnEpisodeRetriesAfterAFailedLoad() {
        let app = launchOnSeverance(failing: Fault.episodeGroup, scenario: UILaunch.Scenario.ready)
        let details = app.buttons[AccessibilityID.ShowDetail.episodeDetails(season: 1, number: 1)]
        app.scroll(to: details)

        details.tap()

        app.retry(AccessibilityID.ShowDetail.retryEpisodeGroup)
    }
}
