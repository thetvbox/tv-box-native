import XCTest

final class SignedInUITests: XCTestCase {
    @MainActor
    func testASignedInUserSeesTheHomeScreenAndCanSignOut() {
        continueAfterFailure = false
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        let welcome = app.staticTexts[AccessibilityID.Home.welcome]
        XCTAssertTrue(welcome.waitForExistence(timeout: UITimeout.element))
        XCTAssertEqual(welcome.label, "Welcome, Tarun")

        app.buttons[AccessibilityID.Home.signOut].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
    }
}
