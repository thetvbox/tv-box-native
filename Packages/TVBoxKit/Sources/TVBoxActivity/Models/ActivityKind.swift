import TVBoxData

/// What the feed can be narrowed to.
public nonisolated enum ActivityKind: String, CaseIterable, Identifiable, Sendable {
    case everything
    case finished
    case rated
    case followed

    public var id: Self { self }

    func includes(_ item: ActivityFeedItem) -> Bool {
        switch (self, item) {
        case (.everything, _): true
        case (.finished, .show(let event)): event.finished
        case (.rated, .show(let event)): event.rating != nil
        case (.followed, .follow): true
        default: false
        }
    }
}
