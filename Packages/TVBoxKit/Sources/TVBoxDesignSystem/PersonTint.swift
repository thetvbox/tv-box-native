import SwiftUI

/// The colours behind people: always the same one for the same username, so a face is known at a glance everywhere.
public nonisolated enum PersonTint {
    /// One of the colours, for picking what sits behind a Memoji or emoji.
    public struct Choice: Identifiable, Sendable {
        public let id: String
        public let name: LocalizedStringResource
        public let color: Color

        init(_ asset: String, _ name: String.LocalizationValue) {
            id = asset
            self.name = LocalizedStringResource(name, bundle: .atURL(Bundle.module.bundleURL))
            color = Color(asset, bundle: .module)
        }
    }

    /// Each carries a white label at 4.5:1 or better in every appearance.
    public static let choices = [
        Choice("PersonBlue", "Blue"), Choice("PersonTeal", "Teal"), Choice("PersonPurple", "Purple"), Choice("PersonOrange", "Orange"),
        Choice("PersonGreen", "Green"), Choice("PersonPink", "Pink"), Choice("PersonIndigo", "Indigo"), Choice("PersonRed", "Red")
    ]
    /// A small odd factor that spreads names with the same letters over different colours.
    private static let spread = 31
    /// How much darker the foot of the circle is than its top.
    private static let shade = 0.18

    public static func choice(for username: String) -> Choice {
        choices[username.lowercased().unicodeScalars.reduce(0) { ($0 * spread + Int($1.value)) % choices.count }]
    }

    public static func color(for username: String) -> Color {
        choice(for: username).color
    }

    /// The colour from the circle's top to its foot.
    public static func colors(_ tint: Color) -> [Color] {
        [tint, tint.mix(with: .black, by: shade)]
    }

    public static func gradient(_ tint: Color) -> LinearGradient {
        LinearGradient(colors: colors(tint), startPoint: .top, endPoint: .bottom)
    }
}

#Preview {
    HStack {
        ForEach(PersonTint.choices) { choice in
            Circle().fill(PersonTint.gradient(choice.color))
        }
    }
    .padding()
}
