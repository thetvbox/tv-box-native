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
    static let uiTestPassArgument = "-uitest-pass"
    static let uiTestSlowArgument = "-uitest-slow"
    static let uiTestGoneArgument = "-uitest-gone"
    static let uiTestLongNamesArgument = "-uitest-long-names"
    static let uiTestSlowSeconds = 2
    static let noticesHeader = "x-tvbox-notices"
    /// 2 reads follow requests and their answers too.
    static let noticesVersion = "2"
    static let sampleUserID = UUID(uuidString: "5A3B1C2D-0000-4000-8000-0000000000A1") ?? UUID()
    static let visitorID = UUID(uuidString: "00000000-0000-0000-0000-000000000000") ?? UUID()
}
