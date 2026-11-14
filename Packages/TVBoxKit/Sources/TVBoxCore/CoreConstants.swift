import Foundation

/// Shared tunables for the cryptographic and launch helpers in Core.
nonisolated enum CoreConstants {
    static let nonceCharset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
    static let nonceRandomBatchSize = 16
    static let hexByteFormat = "%02x"
    static let base64BlockLength = 4
    static let uiTestLaunchArgument = "-uitest"
    static let uiTestScenarioArgument = "-uitest-scenario"
    static let uiTestFailArgument = "-uitest-fail"
    static let sampleUserID = UUID(uuid: (0x5A, 0x3B, 0x1C, 0x2D, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, 0, 0xA1))
}
