import XCTest

/// Apple's age check where the law asks for one: an adult goes on to Home, someone under age is turned away.
final class AgeCheckUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSomeoneUnderAgeIsTurnedAwayAndCanSignOut() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UILaunch.minorArgument])

        XCTAssertTrue(app.element(containing: "TV Box Is for Adults").appears(timeout: UITimeout.navigation))
        app.buttons[AccessibilityID.AgeCheck.signOut].tap()

        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testAnAgeCheckThatFailsCanBeTriedAgain() {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.ready,
            extraArguments: [UILaunch.ageCheckArgument, UILaunch.failArgument, Fault.declaredAge]
        )

        app.retry(AccessibilityID.AgeCheck.retry)

        app.waitForHome()
    }
}
