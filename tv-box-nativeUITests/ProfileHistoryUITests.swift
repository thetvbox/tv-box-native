import XCTest

final class ProfileHistoryUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testHistoryOrderedByServiceGroupsTheFinishedShows() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.showSection("Finished")
        app.buttons[AccessibilityID.Profile.historyOrder].tap()
        app.buttons["Service"].tapWhenReady()

        let andor = app.button(startingWith: "Andor")
        app.scroll(to: andor)
        XCTAssertTrue(andor.exists)

        app.buttons[AccessibilityID.Profile.historyFilter].tap()
        let sciFi = app.buttons[AccessibilityID.Choice.chip("Sci-Fi & Fantasy")]
        sciFi.tapWhenReady()
        XCTAssertTrue(sciFi.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "1 Show").exists, "the posters on top count what's left")
        sciFi.tap()
        XCTAssertTrue(sciFi.waits(for: \.isSelected, toBe: false, timeout: UITimeout.element))
        app.button(startingWith: "Rated,").tapWhenReady()
        app.buttons["Not Rated"].tapWhenReady()
        app.buttons[AccessibilityID.Profile.filterDone].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.clearFilters].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testFiltersSayWhenSomeShowsDidNotLoadAndRetry() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.failArgument, Fault.andor])
        app.showSection("Finished")

        app.buttons[AccessibilityID.Profile.historyFilter].tapWhenReady()

        XCTAssertTrue(app.element(containing: "Some shows didn't load").appears(timeout: UITimeout.element))
        app.retry(AccessibilityID.Profile.retryDetails)
    }

    @MainActor
    func testAnEmptyProfileSaysWhatItsDiaryAndHistoryWillHold() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.ready)
        app.showSection("Diary")
        XCTAssertTrue(app.element(containing: "Nothing Logged Yet").appears(timeout: UITimeout.element))
        app.goBack()

        app.showSection("Finished")

        XCTAssertTrue(app.element(containing: "Nothing Finished Yet").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testFinishedShowsNarrowByServiceCountryAndLanguage() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openShow("Shōgun")
        app.chooseFromOverflowMenu("Mark All Watched")
        app.buttons["Today"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Marked 10 episodes watched").appears(timeout: UITimeout.element))
        app.openTab("Profile")
        app.showSection("Finished")
        app.buttons[AccessibilityID.Profile.historyFilter].tapWhenReady()

        let choices = [AccessibilityID.Choice.service("Hulu")] + ["Japan", "Japanese"].map(AccessibilityID.Choice.chip)
        for choice in choices {
            let button = app.buttons[choice]
            app.scroll(to: button)
            button.tap()
            XCTAssertTrue(button.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        }
        app.buttons[AccessibilityID.Profile.filterDone].tap()

        XCTAssertTrue(app.button(startingWith: "Shōgun").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.button(startingWith: "Andor").exists)
    }
}
