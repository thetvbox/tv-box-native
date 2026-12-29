import Foundation
import Observation
import TVBoxCore
import TVBoxData

/// Shows rated one after another from the profile: stars stay a choice until they're saved, and a show passed over stays as it was.
@MainActor
@Observable
public final class RatingRound: Identifiable {
    /// A show to rate, with the stars it has now.
    public struct Entry: Identifiable, Equatable {
        public let show: ShowRef
        public let finishedAt: Date?
        public let rating: Double?
        /// The average of its seasons, shown in grey until the show has stars of its own.
        public let estimate: Double?

        public var id: Int { show.id }
    }

    public let entries: [Entry]
    public private(set) var position = 0
    /// The stars picked for the show on screen, not saved yet.
    public var picked: Double?
    public private(set) var isSaving = false
    /// How many shows were rated here, for the tap felt with each.
    public private(set) var savedCount = 0
    /// True once the last show was rated or passed over.
    public private(set) var isOver = false
    public private(set) var errorMessage: String?

    private let library: UserLibrary

    init(entries: [Entry], library: UserLibrary) {
        self.entries = entries
        self.library = library
        picked = entries.first?.rating
        isOver = entries.isEmpty
    }

    /// The show on screen, which stays the last one while the page closes.
    public var current: Entry? {
        entries.indices.contains(position) ? entries[position] : entries.last
    }

    /// Whether another show follows this one.
    public var hasMore: Bool {
        position + 1 < entries.count
    }

    /// Whether the stars picked say something new about the show.
    public var canSave: Bool {
        !isSaving && picked != current?.rating
    }

    /// Whether saving would take the show's stars away.
    public var isRemoving: Bool {
        picked == nil && current?.rating != nil
    }

    /// Saves the stars picked, with an undo, and moves on to the next show.
    public func save() async {
        guard canSave, let current else { return }
        isSaving = true
        errorMessage = nil
        let saved = await store(picked, for: current.show)
        isSaving = false
        guard saved else {
            errorMessage = library.ratings.errorMessage ?? DataError.unsavedChange
            return
        }
        savedCount += 1
        advance()
    }

    /// Leaves the show as it is and moves on.
    public func skip() {
        guard !isSaving else { return }
        advance()
    }

    public func dismissError() {
        errorMessage = nil
    }

    private func store(_ rating: Double?, for show: ShowRef) async -> Bool {
        guard let rating else {
            let message = String(localized: "Rating removed", bundle: .module)
            return await library.ratings.remove(showID: show.id, undoMessage: message)
        }
        let row = ShowRating.draft(userID: library.userID, show: show, rating: rating, at: .now)
        return await library.ratings.save(row, undoMessage: String(localized: "Rated \(show.name)", bundle: .module))
    }

    private func advance() {
        guard hasMore else {
            isOver = true
            return
        }
        position += 1
        picked = current?.rating
    }
}

extension ProfileModel {
    /// Rates the finished shows still without stars, from the one tapped on through the rest, and round to those before it.
    public func ratingRound(from show: ShowActivity) -> RatingRound {
        let waiting = unrated
        let start = waiting.firstIndex { $0.showID == show.showID } ?? waiting.startIndex
        let entries = (waiting[start...] + waiting[..<start]).map {
            RatingRound.Entry(show: $0.show, finishedAt: $0.finishedAtUnknown ? nil : $0.finishedAt, rating: nil, estimate: nil)
        }
        return RatingRound(entries: entries, library: library)
    }

    /// Changes one show's stars, or gives it its own where only its seasons have some.
    public func ratingRound(changing rating: ShowRating) -> RatingRound {
        let isFromSeasons = rated.seasonCounts[rating.showID] != nil
        let entry = RatingRound.Entry(
            show: rating.show,
            finishedAt: nil,
            rating: isFromSeasons ? nil : rating.rating,
            estimate: isFromSeasons ? rating.rating : nil
        )
        return RatingRound(entries: [entry], library: library)
    }
}
