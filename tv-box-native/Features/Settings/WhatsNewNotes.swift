import SwiftUI

/// One new feature: an SF Symbol, a short title, and a sentence.
struct WhatsNewFeature: Identifiable {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let symbol: String

    var id: String { symbol }
}

/// What this release brings, shown once after an update and always in Settings.
enum WhatsNewNotes {
    /// The release these notes describe; bump it with new notes so updated devices see them once.
    static let version = "1.4"

    static let features = [
        WhatsNewFeature(
            title: "Real People Only",
            detail: "Apple confirms that new accounts come from the real TV Box.",
            symbol: "checkmark.shield.fill"
        ),
        WhatsNewFeature(
            title: "More Private",
            detail: "Your email stays hidden from everyone, and so does when you were last here.",
            symbol: "lock.fill"
        ),
        WhatsNewFeature(
            title: "Quieter Notifications",
            detail: "Following or rating again and again tells you only once.",
            symbol: "bell.fill"
        )
    ]
}
