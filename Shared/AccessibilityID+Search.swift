import Foundation

/// Search identifiers added beyond the shared list, kept apart so it stays short.
extension AccessibilityID.Search {
    /// One streaming service's chip over the Top 10, by the service's id, such as `search.service.netflix`.
    static func serviceChip(_ service: String) -> String {
        "search.service.\(service)"
    }
}
