import TVBoxData

/// What the Following feed can be narrowed to.
public nonisolated enum ActivityKind: String, CaseIterable, Identifiable, Sendable {
    case everything
    case watching
    case finished
    case rated
    case followed

    public var id: Self { self }

    /// Whether one of the feed's rows is this kind; what someone's watching has its own shelf over the rows.
    func includes(_ item: ActivityFeedItem) -> Bool {
        switch (self, item) {
        case (.everything, _): true
        case (.finished, .show(let event)): event.finished
        case (.rated, .show(let event)): event.rating != nil
        case (.followed, .follow): true
        default: false
        }
    }

    /// Whether the shelf of what friends are watching shows for this kind.
    var showsWatching: Bool { self == .everything || self == .watching }
}
