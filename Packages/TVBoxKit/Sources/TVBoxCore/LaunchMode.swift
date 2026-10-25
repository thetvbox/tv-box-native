import Foundation

/// How the process was launched: normally, or offline in a UI-test scenario.
public nonisolated enum LaunchMode: Equatable, Sendable {
    case live
    case uiTest(UITestScenario)

    public static func detect(arguments: [String] = ProcessInfo.processInfo.arguments) -> LaunchMode {
        #if DEBUG
        guard arguments.contains(CoreConstants.uiTestLaunchArgument) else { return .live }
        let name = arguments.drop { $0 != CoreConstants.uiTestScenarioArgument }.dropFirst().first
        return .uiTest(name.flatMap(UITestScenario.init(rawValue:)) ?? .signedOut)
        #else
        return .live
        #endif
    }
}
