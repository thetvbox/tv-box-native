import XCTest

/// Apple's rating prompt, which comes once a few shows are finished and the member is back on Home.
final class RatingUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFinishingAShowAsksForARatingOnceBackOnHome() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.rating])
        app.waitForHome()
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tapWhenReady()
        XCTAssertTrue(app.showLead.waits(for: \.isHittable, toBe: true, timeout: UITimeout.element))
        app.chooseFromOverflowMenu("Mark All Watched")
        app.buttons["Today"].tapWhenReady()
        let prompt = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", "Enjoying")).firstMatch
        XCTAssertFalse(prompt.appears(timeout: UITimeout.stillness), "It waits until the show's page is left")
        app.goBack()
        XCTAssertTrue(prompt.appears(timeout: UITimeout.element))
    }
}
