import Foundation
import Synchronization

/// Reads from whichever of a service's two addresses can be reached, since some networks and countries block the usual one.
nonisolated final class AddressPicker: Sendable {
    /// How long one address may stay quiet before the other is asked too.
    private let headStart: Duration
    private let usesBackup: Mutex<Bool>
    private let remember: @Sendable (Bool) -> Void

    /// `usesBackup` is what the last launch found, and `remember` keeps what this one does.
    init(
        headStart: Duration = NetworkConstants.addressHeadStart, usesBackup: Bool = false,
        remember: @escaping @Sendable (Bool) -> Void = { _ in }
    ) {
        self.headStart = headStart
        self.usesBackup = Mutex(usesBackup)
        self.remember = remember
    }

    /// The first answer from either address, starting with the one that worked last time.
    func data(from usual: URL, or backup: URL, download: @escaping @Sendable (URL) async throws -> Data) async throws -> Data {
        let startsWithBackup = usesBackup.withLock { $0 }
        let first = startsWithBackup ? backup : usual
        let second = startsWithBackup ? usual : backup
        return try await withThrowingTaskGroup(of: Event.self) { group in
            defer { group.cancelAll() }
            group.addTask { await Self.ask(first, download: download) }
            group.addTask { [headStart] in
                try? await Task.sleep(for: headStart)
                return .headStartOver
            }
            var asked = 1
            var hasFailed = false
            while true {
                guard let event = try await group.next() else { throw CancellationError() }
                switch event {
                case .answered(let url, let data):
                    if url == second { use(backup: !startsWithBackup) }
                    return data
                case .failed(let error) where !Self.isUnreachable(error):
                    throw error
                case .failed(let error):
                    if hasFailed { throw error }
                    hasFailed = true
                case .headStartOver:
                    break
                }
                guard asked == 1 else { continue }
                asked += 1
                group.addTask { await Self.ask(second, download: download) }
            }
        }
    }

    private func use(backup: Bool) {
        usesBackup.withLock { $0 = backup }
        remember(backup)
    }

    private static func ask(_ url: URL, download: @Sendable (URL) async throws -> Data) async -> Event {
        do {
            return .answered(url, try await download(url))
        } catch {
            return .failed(error)
        }
    }

    /// Whether nothing answered at the address, or something else did in its place; any answer of the service's own is final.
    private static func isUnreachable(_ error: any Error) -> Bool {
        guard let code = (error as? URLError)?.code else { return false }
        return NetworkConstants.unreachableCodes.contains(code)
    }
}

/// What happened while waiting for one of the two addresses.
private nonisolated enum Event: Sendable {
    case answered(URL, Data)
    case failed(any Error)
    case headStartOver
}
