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
    static let version = "1.3"

    static let features = [
        WhatsNewFeature(
            title: "New Show Pages",
            detail: "Start a show with one tap, see your next episode first, and check its scores.",
            symbol: "play.tv.fill"
        ),
        WhatsNewFeature(
            title: "Your Picture",
            detail: "Add a photo, a Memoji, or an emoji. Tap your initials on Profile.",
            symbol: "person.crop.circle.fill"
        ),
        WhatsNewFeature(
            title: "A New Watch Time",
            detail: "See your busiest months, and what else you could've done with the hours.",
            symbol: "sparkles.tv.fill"
        ),
        WhatsNewFeature(
            title: "Search by Actor",
            detail: "Type a name to see everything they're in, and who they played.",
            symbol: "person.crop.rectangle.stack.fill"
        ),
        WhatsNewFeature(
            title: "Describe a Show",
            detail: "Forgot the title? Say what it's about, and typos are fine too.",
            symbol: "sparkle.magnifyingglass"
        ),
        WhatsNewFeature(
            title: "Find It with Your Camera",
            detail: "Tap the camera in Search and point it at a poster.",
            symbol: "camera.viewfinder"
        ),
        WhatsNewFeature(
            title: "Safer and More Private",
            detail: "Your email stays hidden from everyone, and new accounts are checked with Apple.",
            symbol: "lock.shield.fill"
        )
    ]
}
