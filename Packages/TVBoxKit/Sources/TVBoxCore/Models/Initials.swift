import Foundation

/// The one or two letters a person without a picture is shown by.
public nonisolated enum Initials {
    /// Longer than any initials; the system answers with the whole name when it can't shorten one.
    private static let longest = 2

    /// The names' initials in the order their language writes them, or the username's first letter without names.
    public static func of(first: String?, last: String?, username: String) -> String {
        let names = [first, last].map { $0?.trimmed ?? "" }
        var components = PersonNameComponents()
        components.givenName = names[0]
        components.familyName = names[1]
        let formatted = components.formatted(.name(style: .abbreviated))
        if (1...longest).contains(formatted.count) { return formatted }
        let letters = names.compactMap(\.first).map { String($0) }.joined()
        return (letters.isEmpty ? String(username.prefix(1)) : letters).uppercased()
    }
}
