import XCTest

final class ProfileAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAnEmptyProfilePassesTheAudit() throws {
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.ready), skipping: .dynamicType)
    }

    @MainActor
    func testAnEmptyProfilePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.ready, extraArguments: arguments))
    }

    @MainActor
    func testAProfileWithShowsPassesTheAudit() throws {
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.watching), skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testAProfileWithShowsPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: arguments))
    }

    /// Out of season Watch Time takes the review's card's place, with its own way into the review.
    @MainActor
    func testWatchTimesWayIntoTheReviewPassesTheAudit() throws {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: RecapSeed.june)
        app.scroll(to: app.buttons[AccessibilityID.Profile.watchTimeReview])
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testWatchTimesWayIntoTheReviewPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: RecapSeed.june + arguments)
        app.scroll(to: app.buttons[AccessibilityID.Profile.watchTimeReview])
        try audit(app)
    }

    @MainActor
    func testTheProfileHistoryPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let arguments = UILaunch.darkModeArguments + UILaunch.largestTextArguments
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: arguments)
        app.showSection("Finished")
        app.scroll(to: app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Andor")).firstMatch)
        try audit(app)
    }
}
