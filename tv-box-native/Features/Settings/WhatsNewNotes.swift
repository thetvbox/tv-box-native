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
    static let version = "1.1"

    static let features = [
        WhatsNewFeature(
            title: "Everything You're Watching",
            detail: "Every show in progress on Home at once, with the next episode and how far through the season you are.",
            symbol: "play.rectangle.on.rectangle.fill"
        ),
        WhatsNewFeature(
            title: "Top 10 on Every Service",
            detail: "Search shows what's really popular on Netflix, Prime Video, Disney+, HBO Max, and Apple TV.",
            symbol: "chart.bar.fill"
        ),
        WhatsNewFeature(
            title: "Watch in One Tap",
            detail: "Where to Watch opens the show right in its streaming app.",
            symbol: "play.circle.fill"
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
        )
    ]
}
