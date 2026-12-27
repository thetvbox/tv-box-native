import Foundation

/// Whether anyone has had an account on this iPhone: until then the app opens to look around, and after it on the welcome page.
@MainActor
public final class DeviceHistory {
    private let defaults: UserDefaults
    /// What earlier versions only ever kept once someone was signed in.
    private let earlierSigns: [String]

    public init(defaults: UserDefaults, earlierSigns: [String] = []) {
        self.defaults = defaults
        self.earlierSigns = earlierSigns
    }

    public var hasHadMember: Bool {
        defaults.bool(forKey: AuthConstants.hasHadMemberKey) || earlierSigns.contains { defaults.object(forKey: $0) != nil }
    }

    func memberArrived() {
        defaults.set(true, forKey: AuthConstants.hasHadMemberKey)
    }
}
