import Foundation

/// When the member last looked at Activity, kept on the device so the tab can badge what arrived since.
public struct ActivitySeenStore {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults, userID: UUID) {
        self.defaults = defaults
        key = ActivityConstants.lastSeenKey(for: userID)
    }

    var lastSeen: Date? {
        get { defaults.object(forKey: key) as? Date }
        nonmutating set { defaults.set(newValue, forKey: key) }
    }
}
