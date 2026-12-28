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
    static let version = "1.5"

    static let features = [
        WhatsNewFeature(
            title: "Know When It's Out",
            detail: "A notification on the day your shows have a new episode, once a day at most. Pick the time in Settings.",
            symbol: "bell.badge.fill"
        ),
        WhatsNewFeature(
            title: "Airing Soon Looks Ahead",
            detail: "See what's coming for every show you're watching, even when you're a season behind.",
            symbol: "calendar"
        ),
        WhatsNewFeature(
            title: "The Right Day",
            detail: "Air dates are more accurate, and in your own time zone.",
            symbol: "checkmark.seal.fill"
        )
    ]
}
