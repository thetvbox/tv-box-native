import SwiftUI

/// The colour behind someone's initials: always the same one for the same username, so a face is known at a glance everywhere.
public nonisolated enum PersonTint {
    private static let colors = [
        "PersonBlue", "PersonTeal", "PersonPurple", "PersonOrange", "PersonGreen", "PersonPink", "PersonIndigo", "PersonRed"
    ].map { Color($0, bundle: .module) }
    /// A small odd factor that spreads names with the same letters over different colours.
    private static let spread = 31

    /// Each carries a white label at 4.5:1 or better in every appearance.
    public static func color(for username: String) -> Color {
        let sum = username.lowercased().unicodeScalars.reduce(0) { ($0 * spread + Int($1.value)) % colors.count }
        return colors[sum]
    }
}

#Preview {
    HStack {
        ForEach(["ada", "grace", "jordan", "linus"], id: \.self) { name in
            Circle().fill(PersonTint.color(for: name))
        }
    }
    .padding()
}
