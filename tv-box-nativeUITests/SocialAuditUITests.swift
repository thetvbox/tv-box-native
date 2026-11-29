import XCTest

final class SocialAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private var darkLargest: [String] {
        UILaunch.darkModeArguments + UILaunch.largestTextArguments
    }

    // As on your own profile, the section picker's half-hidden segments under the tab bar read as clipped text, so these skip it.
    @MainActor
    func testAMembersProfilePassesTheAudit() throws {
        try audit(UILaunch.adasProfile(), skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testAMembersProfilePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        try audit(UILaunch.adasProfile(extraArguments: darkLargest), skipping: .textClipped)
    }

    @MainActor
    func testTheReportSheetPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.adasProfile(extraArguments: darkLargest)
        app.buttons[AccessibilityID.MemberProfile.more].tapWhenReady()
        app.collectionViews.buttons[AccessibilityID.MemberProfile.report].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.reportSend].appears(timeout: UITimeout.navigation))
        try audit(app)
    }

    @MainActor
    func testABlockedProfilePassesTheAudit() throws {
        let app = UILaunch.adasProfile()
        app.buttons[AccessibilityID.MemberProfile.more].tapWhenReady()
        app.collectionViews.buttons[AccessibilityID.MemberProfile.block].tapWhenReady()
        app.buttons[AccessibilityID.MemberProfile.confirmBlock].firstMatch.tapWhenReady()
        XCTAssertTrue(app.element(containing: "@ada Is Blocked").appears(timeout: UITimeout.element))
        // The system's ContentUnavailableView scales its own text, which the audit misreads in light mode at the default size.
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testComparePassesTheAudit() throws {
        let app = UILaunch.adasProfile()
        app.buttons[AccessibilityID.MemberProfile.compare].tap()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Compare.match].waitForValue("72%"))
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testComparePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.adasProfile(extraArguments: darkLargest)
        app.scroll(to: app.buttons[AccessibilityID.MemberProfile.compare])
        app.buttons[AccessibilityID.MemberProfile.compare].tap()
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Compare.match].waitForValue("72%"))
        try audit(app)
    }

    @MainActor
    func testAShowDiaryPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.adasProfile(extraArguments: darkLargest)
        app.showSection("Diary")
        let andor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch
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
        XCTAssertTrue(app.buttons[AccessibilityID.ListDetail.more].appears(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
    }
}
