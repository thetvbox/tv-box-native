import Foundation

extension AccessibilityID {
    /// Choosing by sight, the same in every filter and picker.
    enum Choice {
        /// The posters over the choices, showing what they leave.
        static let preview = "choice.preview"
        /// Shows every service, past the ones most people have.
        static let allServices = "choice.all-services"
        static func service(_ name: String) -> String { "choice.service.\(name)" }
        static func chip(_ title: String) -> String { "choice.chip.\(title)" }
        static let everyone = "choice.everyone"
        static func person(_ name: String) -> String { "choice.person.\(name)" }
    }
}
