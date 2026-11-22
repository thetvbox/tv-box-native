import UIKit

/// The phone's model and iOS version, such as "iPhone18,2 · iOS 27.2", for problem reports.
enum DeviceDescription {
    static var current: String {
        var system = utsname()
        uname(&system)
        let model = withUnsafeBytes(of: system.machine) { bytes in
            String(bytes: bytes.prefix { $0 != 0 }, encoding: .utf8) ?? UIDevice.current.model
        }
        return "\(model) · \(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
    }
}
