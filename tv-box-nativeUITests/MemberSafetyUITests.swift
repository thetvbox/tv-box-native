import XCTest

/// Reporting and blocking members, the safeguards App Store guideline 1.2 asks of apps where members see each other.
final class MemberSafetyUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openMenu(_ app: XCUIApplication, choosing identifier: String) {
        app.buttons[AccessibilityID.MemberProfile.more].tapWhenReady()
        // The menu's own item, since Unblock also shows on a blocked profile.
        app.collectionViews.buttons[identifier].tapWhenReady()
    }

    @MainActor
    private func block(_ app: XCUIApplication) {
        openMenu(app, choosing: AccessibilityID.MemberProfile.block)
        app.buttons[AccessibilityID.MemberProfile.confirmBlock].firstMatch.tapWhenReady()
    }

    @MainActor
    private func report(_ app: XCUIApplication, reason: String) {
        openMenu(app, choosing: AccessibilityID.MemberProfile.report)
        let send = app.buttons[AccessibilityID.MemberProfile.reportSend]
        XCTAssertTrue(send.appears(timeout: UITimeout.navigation))
        XCTAssertFalse(send.isEnabled)
        app.buttons[reason].tapWhenReady()
        app.descendants(matching: .any).matching(identifier: AccessibilityID.MemberProfile.reportDetails).firstMatch
            .tapAndType("Their list names are rude.")
        send.tap()
    }

    @MainActor
    private func blockedNotice(_ app: XCUIApplication) -> XCUIElement {
        app.element(containing: "@ada Is Blocked")
    }

    @MainActor
    func testAReportThanksYouAndBlockingFromItHidesTheirProfileUntilUnblocked() {
        let app = UILaunch.adasProfile()

        report(app, reason: "Spam or a fake account")
        XCTAssertTrue(app.element(containing: "Thanks for Letting Us Know").appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.MemberProfile.reportBlock].tap()

        XCTAssertTrue(blockedNotice(app).appears(timeout: UITimeout.navigation))
        XCTAssertFalse(app.buttons[AccessibilityID.MemberProfile.compare].exists)
        app.buttons[AccessibilityID.MemberProfile.unblock].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testABlockEndsTheirFollowOfYouAndTheyCanStillBeReported() {
        let app = UILaunch.adasProfile()
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.following].label.contains("1 Following"))

        block(app)
        XCTAssertTrue(blockedNotice(app).appears(timeout: UITimeout.element))
        report(app, reason: "Harassment or bullying")
        XCTAssertTrue(app.element(containing: "Your report will be reviewed within 24 hours.").appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.MemberProfile.reportBlock].exists)
        app.buttons["Done"].tap()

        openMenu(app, choosing: AccessibilityID.MemberProfile.unblock)
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.following].waitForLabel(containing: "0 Following"))
    }

    @MainActor
    func testABlockOrReportThatFailsSaysSoAndCanBeTriedAgain() {
        let app = UILaunch.adasProfile(extraArguments: [
            UILaunch.failArgument, Fault.block, UILaunch.failArgument, Fault.memberReport, UILaunch.slowArgument, Fault.memberReport
        ])

        block(app)
        XCTAssertTrue(app.alerts["Couldn't Save"].appears(timeout: UITimeout.element))
        app.alerts.buttons.firstMatch.tap()
        XCTAssertFalse(blockedNotice(app).exists)

        report(app, reason: "Something else")
        XCTAssertTrue(app.activityIndicators.firstMatch.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.alerts["Couldn't Send"].appears(timeout: UITimeout.element))
        app.alerts.buttons.firstMatch.tap()
        app.buttons[AccessibilityID.MemberProfile.reportSend].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Thanks for Letting Us Know").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testBlockedMembersInSettingsCanBeUnblocked() {
        let app = UILaunch.adasProfile()
        block(app)
        XCTAssertTrue(blockedNotice(app).appears(timeout: UITimeout.element))

        app.openSettings()
        let blockedMembers = app.buttons[AccessibilityID.Settings.blockedMembers]
        app.scroll(to: blockedMembers)
        blockedMembers.tap()
        app.buttons[AccessibilityID.BlockedMembers.member("ada")].tapWhenReady()

        XCTAssertTrue(app.element(containing: "No Blocked Members").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testBlockedMembersThatCannotLoadOfferToTryAgain() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.failArgument, Fault.blocks])
        app.openSettings()
        let blockedMembers = app.buttons[AccessibilityID.Settings.blockedMembers]
        app.scroll(to: blockedMembers)
        blockedMembers.tap()

        app.retry(AccessibilityID.BlockedMembers.retry)

        XCTAssertTrue(app.element(containing: "No Blocked Members").appears(timeout: UITimeout.element))
    }
}
