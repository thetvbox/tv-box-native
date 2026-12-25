import TVBoxData

/// What Where to Watch has to say: still finding out, the service the show streams on, or that it streams nowhere here.
public nonisolated enum WatchOffer: Equatable, Sendable {
    /// Whether the service's app can be opened on the show.
    public enum Link: Equatable, Sendable {
        case loading
        case ready(WatchLink)
        case missing
    }

    case loading
    case service(name: String, logoPath: String?, link: Link)
    case nowhere

    /// The link that opens the show, once there is one.
    public var link: WatchLink? {
        if case let .service(_, _, .ready(link)) = self { link } else { nil }
    }

    /// True while the service is known but its link is still on the way.
    public var isFindingLink: Bool {
        if case .service(_, _, .loading) = self { true } else { false }
    }
}
