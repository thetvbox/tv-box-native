import Foundation

/// The version people see, such as "1.3".
enum AppVersion {
    static var current: String {
        Bundle.main.object(forInfoDictionaryKey: SettingsViewConstants.versionKey) as? String ?? ""
    }
}
