/// Suspends callers of `wait()` until `open()` is called.
public actor AsyncGate {
    private var waiting: [CheckedContinuation<Void, Never>] = []
    private var watching: [CheckedContinuation<Void, Never>] = []
    private var isOpen = false

    public init() {}

    public func wait() async {
        if isOpen { return }
        await withCheckedContinuation { continuation in
            waiting.append(continuation)
            watching.forEach { $0.resume() }
            watching.removeAll()
        }
    }

    /// Returns once someone is waiting at the gate.
    public func arrival() async {
        if !waiting.isEmpty { return }
        await withCheckedContinuation { watching.append($0) }
    }

    public func open() {
        isOpen = true
        waiting.forEach { $0.resume() }
        waiting.removeAll()
    }
}
