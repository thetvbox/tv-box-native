import XCTest

extension ScreenTourUITests {
    /// Two friends' faces over the feed, its menu, one kind of activity from one person, and the page of what they're watching.
    @MainActor
    func captureActivityFilters() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.friends] + style)
        let ada = app.buttons[AccessibilityID.Choice.person("Ada Lovelace")]
        XCTAssertTrue(ada.appears())
        capture(app, "31-activity-faces")
        ada.tap()
        app.buttons[AccessibilityID.Activity.filters].tapWhenReady()
        XCTAssertTrue(app.buttons["Finished Shows"].appears())
        capture(app, "31a-activity-kinds")
        app.buttons["Finished Shows"].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Activity.appliedFilter].appears())
        capture(app, "31b-activity-filtered")
    }
}
