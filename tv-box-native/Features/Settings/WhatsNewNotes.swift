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
            title: "Up Next on Every Tab",
            detail: "The next episode waits above the tab bar, like Music's player.",
            symbol: "rectangle.bottomthird.inset.filled"
        ),
        WhatsNewFeature(
            title: "Search by Service and Genre",
            detail: "Pick Netflix or Comedy as you type, and the results narrow with live counts.",
            symbol: "magnifyingglass"
        ),
        WhatsNewFeature(
            title: "Your Profile",
            detail: "Stats, a chart of your ratings, a diary of every episode, and your finished shows.",
            symbol: "chart.bar.fill"
        ),
        WhatsNewFeature(
            title: "Members",
            detail: "Find everyone in the group and follow them with a tap or a swipe.",
            symbol: "person.2.fill"
        )
    ]
}
