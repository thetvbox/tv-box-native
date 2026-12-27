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
            title: "Yours to Share",
            detail: "Only people you approve see what you watch now. Everyone who already follows you still does.",
            symbol: "lock.fill"
        ),
        WhatsNewFeature(
            title: "Find Your People",
            detail: "Search by name, or share your link or code. Ask to follow, and answer requests.",
            symbol: "person.2.fill"
        ),
        WhatsNewFeature(
            title: "Activity Is Your Friends",
            detail: "Tap a face to see one person, or pick just ratings or finished shows.",
            symbol: "person.crop.circle.badge.checkmark"
        ),
        WhatsNewFeature(
            title: "Already Partway Through?",
            detail: "Start a show at the episode you're on, in one step.",
            symbol: "forward.end.fill"
        )
    ]
}
