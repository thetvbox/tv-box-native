import XCTest

final class SupportUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testANotificationSwipesAwayAndClearAllEmptiesTheListAfterConfirming() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.bell(labelled: "label BEGINSWITH %@", "Notifications").tapWhenReady()
        let follow = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "@ada started following you")).firstMatch
        XCTAssertTrue(follow.appears(timeout: UITimeout.navigation))

        follow.swipeLeft()
        app.buttons["Delete"].tapWhenReady()
        XCTAssertTrue(follow.disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Notifications.more].tapWhenReady()
        app.buttons["Clear All"].tapWhenReady()
        app.buttons.matching(identifier: AccessibilityID.Notifications.confirmClear).firstMatch.tapWhenReady()

        XCTAssertTrue(app.element(containing: "No notifications yet").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAProblemThatFailsToSendShowsItWorkingKeepsTheReportAndSendsOnRetry() {
        let arguments = [UILaunch.slowArgument, Fault.report, UILaunch.failArgument, Fault.report]
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openSettings()
        let report = app.buttons[AccessibilityID.Settings.reportProblem]
        app.scroll(to: report)
        report.tap()

        app.textFields[AccessibilityID.Settings.reportTitle].tapAndType("Search froze")
        let details = app.descendants(matching: .any).matching(identifier: AccessibilityID.Settings.reportDetails).firstMatch
        details.tapAndType("Typing a long name froze the list.")
        let send = app.buttons[AccessibilityID.Settings.reportSend]
        send.tap()
        XCTAssertTrue(app.activityIndicators.firstMatch.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.alerts["Couldn't Send"].appears(timeout: UITimeout.element))
        app.alerts.buttons.firstMatch.tap()
        send.tapWhenReady()

        XCTAssertTrue(app.element(containing: "Thanks for Reporting").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: AccessibilityID.Settings.reportLink).firstMatch.exists)
    }

    @MainActor
    func testClosingAReportWithWordsInItAsksFirst() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()
        let report = app.buttons[AccessibilityID.Settings.reportProblem]
        app.scroll(to: report)
        report.tap()

        app.textFields[AccessibilityID.Settings.reportTitle].tapAndType("Search froze")
        app.buttons[AccessibilityID.Settings.reportCancel].tap()
        let discard = app.buttons.matching(identifier: AccessibilityID.Settings.reportDiscard).firstMatch
        discard.tapWhenReady()

        let sheet = app.descendants(matching: .any)[AccessibilityID.Settings.reportSheet].firstMatch
        XCTAssertTrue(sheet.disappears(timeout: UITimeout.element))
    }
}
