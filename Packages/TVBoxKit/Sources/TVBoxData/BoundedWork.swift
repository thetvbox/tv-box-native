import Foundation

/// Runs `work` for each input, at most `width` at a time, keeping the answers that came back.
public nonisolated func boundedResults<Input: Hashable & Sendable, Output: Sendable>(
    for inputs: [Input],
    width: Int = DataLimits.concurrentRequests,
    _ work: @escaping @Sendable (Input) async -> Output?
) async -> [Input: Output] {
    await withTaskGroup(of: (Input, Output?).self) { group in
        var waiting = inputs.makeIterator()
        for _ in 0..<max(width, 1) {
            guard let input = waiting.next() else { break }
            group.addTask { (input, await work(input)) }
        }
        var results: [Input: Output] = [:]
        for await (input, output) in group {
            if let output { results[input] = output }
            if let next = waiting.next() { group.addTask { (next, await work(next)) } }
        }
        return results
    }
}
