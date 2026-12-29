import Foundation

/// Usernames worth trying for a name: the name itself, then with a number that grows until one is likely free.
nonisolated enum UsernameIdeas {
    private static let largestDigit = 9
    /// Leaves room for the longest number after the name.
    private static let longestStem = 16
    private static let shortestNumber = 2
    private static let longestNumber = 4

    static func randomDigit() -> Int { .random(in: 0...largestDigit) }

    /// None when the name has no letter a username can hold, even spelled in Latin letters.
    static func ideas(for name: String, digit: () -> Int) -> [String] {
        let latin = name.applyingTransform(.toLatin, reverse: false) ?? name
        let plain = latin.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).lowercased()
        let stem = String(plain.filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }.prefix(longestStem))
        guard !stem.isEmpty else { return [] }
        let numbered = (shortestNumber...longestNumber).map { count in stem + (0..<count).map { _ in String(digit()) }.joined() }
        return ([stem] + numbered).filter(AuthConstants.isValidUsername)
    }
}
