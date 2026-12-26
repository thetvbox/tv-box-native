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
        let follow = app.button(containing: "@ada started following you")
        XCTAssertTrue(follow.appears(timeout: UITimeout.navigation))

        follow.swipeLeft()
        app.tapSwipeAction("Delete")
        XCTAssertTrue(follow.disappears(timeout: UITimeout.element))
        app.chooseFromOverflowMenu("Clear All")
        app.tapWhenSettled(AccessibilityID.Notifications.confirmClear)

        XCTAssertTrue(app.element(containing: "No Notifications Yet").appears(timeout: UITimeout.element))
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
        let details = app.anyElement(AccessibilityID.Settings.reportDetails)
        details.tapAndType("Typing a long name froze the list.")
        let send = app.buttons[AccessibilityID.Settings.reportSend]
        send.tap()
        XCTAssertTrue(app.activityIndicators.firstMatch.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.alerts["Couldn't Send"].appears(timeout: UITimeout.element))
        app.alerts.buttons.firstMatch.tap()
        send.tapWhenReady()

        XCTAssertTrue(app.element(containing: "Thanks for Reporting").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.anyElement(AccessibilityID.Settings.reportLink).exists)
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

        let sheet = app.anyElement(AccessibilityID.Settings.reportSheet)
        XCTAssertTrue(sheet.disappears(timeout: UITimeout.element))
    }
}
