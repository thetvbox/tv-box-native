import Foundation

/// Empty defaults for one test, whose file goes when the test does.
public final class TestDefaults {
    private let suite = "tvbox-test-\(UUID().uuidString)"
    public let values: UserDefaults

    public init() {
        values = UserDefaults(suiteName: suite) ?? .standard
    }

    deinit {
        values.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: .libraryDirectory.appending(path: "Preferences/\(suite).plist"))
    }
}
