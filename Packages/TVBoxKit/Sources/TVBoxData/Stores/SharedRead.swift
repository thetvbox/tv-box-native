/// How new a read has to be for whoever asks.
public nonisolated enum Reread: Sendable {
    /// One that starts after it's asked for, as pull to refresh needs.
    case always
    /// One under way, or back in the last moments, will do.
    case unlessRecent
}

/// A read several pages ask for at once: they share the one under way, which finishes even when the page that asked first is left.
@MainActor
final class SharedRead {
    private let recent: Duration
    private var underWay: Task<Void, Never>?
    private var cameBack: ContinuousClock.Instant?
    /// True once whoever this reads for has signed out, so nothing is asked without a session.
    private(set) var isClosed = false

    init(recent: Duration = .seconds(DataLimits.recentReadSeconds)) {
        self.recent = recent
    }

    /// Runs `work`, which says whether it succeeded, or waits for a run that's new enough.
    func run(_ reread: Reread, _ work: @escaping @MainActor () async -> Bool) async {
        switch reread {
        case .always: await underWay?.value
        case .unlessRecent: if underWay == nil, isRecent { return }
        }
        if let underWay { return await underWay.value }
        guard !isClosed else { return }
        let reading = Task {
            cameBack = await work() ? .now : nil
            underWay = nil
        }
        underWay = reading
        await reading.value
    }

    /// Starts nothing more; a read under way still finishes.
    func close() {
        isClosed = true
    }

    private var isRecent: Bool {
        cameBack.map { $0.duration(to: .now) < recent } ?? false
    }
}
