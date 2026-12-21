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
            detail: "Import from TV Time, Trakt, a spreadsheet, a PDF, a note, or a screenshot. Apple Intelligence reads it for you.",
            symbol: "square.and.arrow.down.on.square.fill"
        ),
        WhatsNewFeature(
            title: "Picks for You",
            detail: "Shows chosen from the ones you love, and searches in plain words like “short British mysteries.”",
            symbol: "sparkles"
        ),
        WhatsNewFeature(
            title: "No Spoilers",
            detail: "Hide episode names, stills, and summaries past where you are, on your shows and in friends' diaries.",
            symbol: "eye.slash.fill"
        ),
        WhatsNewFeature(
            title: "React to Friends",
            detail: "Leave a reaction on what friends watch, and get a Sunday recap of their week.",
            symbol: "heart.circle.fill"
        ),
        WhatsNewFeature(
            title: "Your Year in Hours",
            detail: "Your profile shows the hours and episodes you watched in every year.",
            symbol: "hourglass"
        ),
        WhatsNewFeature(
            title: "Siri and Calendar",
            detail: "Ask Siri how much you've watched, add a show to your watchlist by voice, and put new episodes on your calendar.",
            symbol: "calendar.badge.plus"
        )
    ]
}
