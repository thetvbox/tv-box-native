import Foundation

/// Shared tunables for the cryptographic and launch helpers in Core.
nonisolated enum CoreConstants {
    static let nonceCharset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
    static let nonceRandomBatchSize = 16
    static let hexByteFormat = "%02x"
    static let base64BlockLength = 4
    static let uiTestLaunchArgument = "-uitest"
    static let uiTestScenarioArgument = "-uitest-scenario"
}
