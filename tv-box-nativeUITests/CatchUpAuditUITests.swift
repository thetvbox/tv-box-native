import XCTest

final class CatchUpAuditUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCatchMeUpPassesTheAudit() throws {
        try audit(CatchUpUITests.openCatchUp(), skipping: .dynamicType)
    }

    @MainActor
    func testCatchMeUpPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        try audit(CatchUpUITests.openCatchUp(extraArguments: UILaunch.darkModeArguments + UILaunch.largestTextArguments))
    }
}
