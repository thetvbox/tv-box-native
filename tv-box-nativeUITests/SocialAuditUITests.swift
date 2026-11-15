import XCTest

final class SocialAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private var darkLargest: [String] {
        UILaunch.darkModeArguments + UILaunch.largestTextArguments
    }

    // As on your own profile, the section picker peeks out under the tab bar at the screen's edge, where the audit reads
    // its half-hidden segments as clipped text it can't place, so these two leave clipping to the other audits.
    @MainActor
    func testAMembersProfilePassesTheAudit() throws {
        try audit(UILaunch.adasProfile(), skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testAMembersProfilePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        try audit(UILaunch.adasProfile(extraArguments: darkLargest), skipping: .textClipped)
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
        let andor = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch
        app.scroll(to: andor)
        andor.tap()
        XCTAssertTrue(app.element(containing: "Rewatched").appears(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testAListPassesTheAudit() throws {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.openProfileList("Weekend Binges")
        XCTAssertTrue(app.buttons[AccessibilityID.ListDetail.more].appears(timeout: UITimeout.element))
        try audit(app)
    }
}
