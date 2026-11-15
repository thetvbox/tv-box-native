import Foundation

/// One page of Year in Review, in the order they're told; a page is left out when its year has nothing for it.
public nonisolated enum RecapChapter: String, CaseIterable, Identifiable, Sendable {
    case opening
    case watching
    case months
    case finished
    case favorites
    case ratings
    case rewatches
    case sharing

    public var id: String { rawValue }
}

public nonisolated extension YearRecap {
    /// The pages this year fills, always opening and ending with the share card.
    var chapters: [RecapChapter] {
        RecapChapter.allCases.filter { chapter in
            switch chapter {
            case .opening, .sharing: true
            case .watching, .months, .favorites: episodesWatched > 0
            case .finished: !finished.isEmpty
            case .ratings: !ratings.isEmpty
            case .rewatches: !rewatches.isEmpty
            }
        }
    }
}
