import Foundation

/// Show Detail identifiers added beyond the shared list, kept apart so it stays short.
extension AccessibilityID.ShowDetail {
    /// One season's progress card, such as `show-detail.season-progress.2`.
    static func seasonProgress(_ season: Int) -> String {
        "show-detail.season-progress.\(season)"
    }
}
