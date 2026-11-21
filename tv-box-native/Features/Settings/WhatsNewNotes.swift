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
    static let version = "1.0"

    static let features = [
        WhatsNewFeature(
            title: "Now Watching",
            detail: "Your shows in progress as cards with the next episode, a tap away from watched.",
            symbol: "play.rectangle.on.rectangle.fill"
        ),
        WhatsNewFeature(
            title: "Catch Me Up",
            detail: "A spoiler-free retelling of the story so far, written on your iPhone by Apple Intelligence.",
            symbol: "apple.intelligence"
        ),
        WhatsNewFeature(
            title: "Widgets and Siri",
            detail: "Check off the next episode from the Home Screen, the Lock Screen, Control Center, or Siri.",
            symbol: "widget.small"
        ),
        WhatsNewFeature(
            title: "Activity",
            detail: "What your friends are watching and rating, as it happens, with a push when it's about you.",
            symbol: "person.2.wave.2.fill"
        ),
        WhatsNewFeature(
            title: "Year in Review",
            detail: "Your year in TV as full-screen stories, with a card to share.",
            symbol: "sparkles"
        )
    ]
}
