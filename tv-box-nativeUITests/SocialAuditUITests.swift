import XCTest

/// Runs Apple's accessibility audit on another member's profile, Compare, a member's diary of a show, and a list.
final class SocialAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private var darkLargest: [String] {
        UILaunch.darkModeArguments + UILaunch.largestTextArguments
    }

    /// Dynamic Type is checked by the largest-text run below; at the default size the audit misreads list rows, as in Settings.
    @MainActor
    func testAMembersProfilePassesTheAudit() throws {
        try audit(UILaunch.adasProfile(), skipping: .dynamicType)
    }

    @MainActor
    func testAMembersProfilePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        try audit(UILaunch.adasProfile(extraArguments: darkLargest))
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
        XCTAssertTrue(app.element(mentioning: "12 Episodes").waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }

    @MainActor
    func testAListPassesTheAudit() throws {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching)
        app.scroll(to: app.buttons["Lists"])
        app.buttons["Lists"].tap()
        let list = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Weekend Binges")).firstMatch
        app.scroll(to: list)
        list.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ListDetail.more].waitForExistence(timeout: UITimeout.element))
        try audit(app)
    }
}
