import XCTest

extension ScreenTourUITests {
    /// Two friends' shows over what each did, then the feed's one menu and only the follows it picks.
    @MainActor
    func captureActivityKinds() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.friends] + style)
        XCTAssertTrue(app.anyElement(AccessibilityID.Activity.watching).appears())
        capture(app, "31-activity-friends")
        let kind = app.buttons[AccessibilityID.Activity.kind]
        app.scroll(to: kind)
        kind.tap()
        XCTAssertTrue(app.buttons["Follows"].appears())
        capture(app, "31a-activity-kinds")
        app.buttons["Follows"].tap()
        capture(app, "31b-activity-follows")
    }
}
