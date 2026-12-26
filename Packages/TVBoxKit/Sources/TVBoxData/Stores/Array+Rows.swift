import Foundation

extension Array {
    /// Puts an element back at its old position, or at the end when the array is now shorter.
    mutating func reinsert(_ element: Element, at index: Int) {
        insert(element, at: Swift.min(index, count))
    }

    /// The elements in order, in groups of at most `size`.
    nonisolated func chunked(by size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0 + size, count)]) }
    }
}
