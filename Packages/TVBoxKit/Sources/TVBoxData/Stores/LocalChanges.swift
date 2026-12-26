/// The rows changed here, so a read that overlapped a change keeps it and takes the server's word for everything else.
nonisolated struct LocalChanges<Key: Hashable> {
    private var counts: [Key: Int] = [:]
    private var saving: [Key: Int] = [:]

    /// Notes a change as it starts saving; `end` follows once the server has answered.
    mutating func begin(_ key: Key) {
        counts[key, default: 0] += 1
        saving[key, default: 0] += 1
    }

    mutating func end(_ key: Key) {
        saving[key, default: 1] -= 1
        if saving[key] == 0 { saving[key] = nil }
    }

    /// Whether a row changed since `before` was taken, or was still saving then or now.
    func overlap(_ key: Key, since before: Self) -> Bool {
        counts[key] != before.counts[key] || saving[key] != nil || before.saving[key] != nil
    }

    /// The rows just read, with this device's version of any that changed while they were being read.
    func merging<Row>(_ fetched: [Row], into current: [Row], since before: Self, by key: (Row) -> Key) -> [Row] {
        current.filter { overlap(key($0), since: before) } + fetched.filter { !overlap(key($0), since: before) }
    }
}
