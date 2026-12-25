import Foundation

/// How alike two names are, for forgiving typos and misread letters.
public nonisolated enum Likeness {
    /// From 0 to 1, by the edits that turn one into the other.
    public static func share(of name: String, and other: String) -> Double {
        let left = Array(name), right = Array(other)
        let longest = max(left.count, right.count)
        guard longest > 0 else { return 0 }
        var beforeLast: [Int] = []
        var previous = Array(0 ... right.count)
        for (row, character) in left.enumerated() {
            var current = [row + 1]
            for (column, other) in right.enumerated() {
                var edits = min(previous[column + 1] + 1, current[column] + 1, previous[column] + (character == other ? 0 : 1))
                // Two letters typed the wrong way around are one slip, not two.
                if row > 0, column > 0, character == right[column - 1], left[row - 1] == other {
                    edits = min(edits, beforeLast[column - 1] + 1)
                }
                current.append(edits)
            }
            (beforeLast, previous) = (previous, current)
        }
        return 1 - Double(previous[right.count]) / Double(longest)
    }
}
