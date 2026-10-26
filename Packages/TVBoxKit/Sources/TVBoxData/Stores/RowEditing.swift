import Foundation

extension Array {
    /// Puts an element back at its old position, or at the end when the array is now shorter.
    mutating func reinsert(_ element: Element, at index: Int) {
        insert(element, at: Swift.min(index, count))
    }
}
