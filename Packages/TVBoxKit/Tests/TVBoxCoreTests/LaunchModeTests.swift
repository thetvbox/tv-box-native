import Testing
@testable import TVBoxCore

struct LaunchModeTests {
    @Test func defaultsToLive() {
        #expect(LaunchMode.detect(arguments: ["app"]) == .live)
    }

    @Test func uiTestArgumentSelectsTheSignedOutScenario() {
        #expect(LaunchMode.detect(arguments: ["app", CoreConstants.uiTestLaunchArgument]) == .uiTest(.signedOut))
    }

    @Test(arguments: UITestScenario.allCases)
    func scenarioArgumentSelectsThatScenario(scenario: UITestScenario) {
        let arguments = ["app", CoreConstants.uiTestLaunchArgument, CoreConstants.uiTestScenarioArgument, scenario.rawValue]
        #expect(LaunchMode.detect(arguments: arguments) == .uiTest(scenario))
    }

    @Test func anUnknownScenarioFallsBackToSignedOut() {
        let arguments = ["app", CoreConstants.uiTestLaunchArgument, CoreConstants.uiTestScenarioArgument, "nonsense"]
        #expect(LaunchMode.detect(arguments: arguments) == .uiTest(.signedOut))
    }

    @Test func aScenarioWithoutTheOfflineArgumentIsIgnored() {
        #expect(LaunchMode.detect(arguments: ["app", CoreConstants.uiTestScenarioArgument, "ready"]) == .live)
    }
}
