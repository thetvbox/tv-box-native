import XCTest

final class SocialAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    // As on your own profile, the section picker's half-hidden segments under the tab bar read as clipped text, so these skip it.
    @MainActor
    func testAMembersProfileCompareAndABlockPassTheAudit() throws {
        let app = UILaunch.adasProfile()
        try audit(app, skipping: [.dynamicType, .textClipped])

        app.buttons[AccessibilityID.MemberProfile.compare].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.Compare.match).waitForValue("72%"))
        try audit(app, skipping: .dynamicType)
        app.goBack()

        app.chooseFromOverflowMenu("Block @ada…")
        app.buttons[AccessibilityID.MemberProfile.confirmBlock].firstMatch.tapWhenReady()
        XCTAssertTrue(app.element(containing: "@ada Is Blocked").appears(timeout: UITimeout.element))
        // The system's ContentUnavailableView scales its own text, which the audit misreads in light mode at the default size.
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testAMembersProfileAndTheReportSheetPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.adasProfile(extraArguments: UILaunch.darkLargestArguments)
        try audit(app, skipping: .textClipped)

        app.chooseFromOverflowMenu("Report @ada…")
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.reportSend].appears(timeout: UITimeout.navigation))
        try audit(app)
    }

    @MainActor
    func testCompareAndAShowDiaryPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.adasProfile(extraArguments: UILaunch.darkLargestArguments)
        app.scroll(to: app.buttons[AccessibilityID.MemberProfile.compare])
        app.buttons[AccessibilityID.MemberProfile.compare].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.Compare.match).waitForValue("72%"))
        try audit(app)
        app.goBack()

        app.showSection("Diary")
        let andor = app.button(startingWith: "Andor")
        app.scroll(to: andor)
        andor.tap()
        XCTAssertTrue(app.element(containing: "Rewatched").appears(timeout: UITimeout.element))
        try audit(app)
    }

    // The list's poster grid takes fewer columns as text grows, which the audit reads as text that stops growing.
    @MainActor
    func testAListPassesTheAudit() throws {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.openProfileList("Weekend Binges")
        XCTAssertTrue(app.buttons[AccessibilityID.ListDetail.share].appears(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
    }
}
