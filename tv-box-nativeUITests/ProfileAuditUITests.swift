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
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.ready, extraArguments: UILaunch.darkLargestArguments))
    }

    @MainActor
    func testAProfileWithShowsPassesTheAudit() throws {
        try audit(UILaunch.profile(scenario: UILaunch.Scenario.watching), skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testAProfileAndItsHistoryPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: UILaunch.darkLargestArguments)
        try audit(app)

        app.showSection("Finished")
        app.scroll(to: app.button(startingWith: "Andor"))
        try audit(app)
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
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: RecapSeed.june + UILaunch.darkLargestArguments)
        app.scroll(to: app.buttons[AccessibilityID.Profile.watchTimeReview])
        try audit(app)
    }
}
