import XCTest

/// Apple's rating prompt, which comes once a few shows are finished and the member is back on Home.
final class RatingUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFinishingAShowAsksForARatingOnceBackOnHome() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: ["-uitest-rating"])
        app.waitForHome()
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tapWhenReady()
        // The page moves down to the next episode by itself, so Mark All is back up from there.
        let next = app.buttons[AccessibilityID.ShowDetail.episode(season: 1, number: 4)]
        XCTAssertTrue(next.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        app.waitForStillness()
        app.tapMenu(app.buttons[AccessibilityID.ShowDetail.markAll], up: false)
        app.buttons["Today"].tapWhenReady()
        let prompt = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", "Enjoying")).firstMatch
        XCTAssertFalse(prompt.waitForExistence(timeout: UITimeout.navigation), "It waits until the show's page is left")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(prompt.appears(timeout: UITimeout.element))
    }
}
