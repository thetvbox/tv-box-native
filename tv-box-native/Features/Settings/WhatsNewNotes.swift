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
    static let version = "1.6"

    static let features = [
        WhatsNewFeature(
            title: "Friends Are Easier to Add",
            detail: "Find and invite people from one button at the top of your profile.",
            symbol: "person.badge.plus"
        ),
        WhatsNewFeature(
            title: "Rate Without a Slip",
            detail: "Each finished show gets a page of stars, and nothing is saved until you press Rate.",
            symbol: "star.fill"
        ),
        WhatsNewFeature(
            title: "Edit Your Profile",
            detail: "Your photo, name, and username in one place in Settings. You can change your username now.",
            symbol: "person.crop.circle.fill"
        ),
        WhatsNewFeature(
            title: "See Your Passkeys",
            detail: "Where each is kept and when it was last used, with a way to remove one.",
            symbol: "person.badge.key.fill"
        )
    ]
}
