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

        // Progress sits under the titled Ratings section, below the first screen of the page.
        app.scroll(toExisting: app.staticTexts[AccessibilityID.ShowDetail.progress])
        XCTAssertTrue(app.staticTexts[AccessibilityID.ShowDetail.progress].exists)
    }

    @MainActor
    func testTheServiceAndListSheetsSayWhyTheyCouldNotLoadAndRetry() {
        let app = launchOnSeverance(failing: Fault.services, Fault.services, Fault.listMembership)
        let change = app.buttons[AccessibilityID.ShowDetail.streaming]
        app.scroll(to: change)

        change.tap()
        app.retry(AccessibilityID.ShowDetail.retryProviders)
        XCTAssertTrue(app.buttons["Netflix"].appears(timeout: UITimeout.element))
        app.buttons["Close"].tap()
        app.buttons[AccessibilityID.ShowDetail.lists].tapWhenReady()
        app.retry(AccessibilityID.ShowDetail.retryLists)

        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Weekend Binges")).firstMatch.exists)
    }

    @MainActor
    func testAServiceListThatComesBackEmptySaysSo() {
        // Search's front page reads the list first, then the picker.
        let empty = [UILaunch.goneArgument, Fault.services, UILaunch.goneArgument, Fault.services]
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: empty)
        app.waitForHome()
        app.openShow()
        let change = app.buttons[AccessibilityID.ShowDetail.streaming]
        app.scroll(to: change)

        change.tap()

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
