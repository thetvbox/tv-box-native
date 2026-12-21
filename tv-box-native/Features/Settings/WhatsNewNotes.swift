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
    static let version = "1.2"

    static let features = [
        WhatsNewFeature(
            title: "Bring Your History",
            detail: "Import from TV Time, Trakt, spreadsheets, PDFs, notes or screenshots.",
            symbol: "square.and.arrow.down.on.square.fill"
        ),
        WhatsNewFeature(title: "Picks for You", detail: "Shows picked for you, and searches in plain words.", symbol: "sparkles"),
        WhatsNewFeature(title: "Hide Spoilers", detail: "Now hides episode names and friends' diaries too.", symbol: "eye.slash.fill"),
        WhatsNewFeature(
            title: "React to Friends",
            detail: "React to what friends watch, and get notified when they react to you.",
            symbol: "heart.circle.fill"
        ),
        WhatsNewFeature(title: "Sunday Recap", detail: "A weekly roundup of what friends watched.", symbol: "newspaper.fill"),
        WhatsNewFeature(title: "Your Year in Hours", detail: "Hours and episodes watched for each year.", symbol: "hourglass"),
        WhatsNewFeature(
            title: "Siri and Calendar",
            detail: "Ask Siri about your watching, and add new episodes to your calendar.",
            symbol: "calendar.badge.plus"
        )
    ]
}
