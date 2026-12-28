import Foundation

/// How Profile groups first-air dates into decades, and how long a profile it has read counts as current.
nonisolated enum ProfileConstants {
    static let decadeLength = 10
    /// A profile opened again after this long shows what it has at once and reads itself again behind the scenes.
    static let staleAfterSeconds: TimeInterval = 60
    /// More of anything than this is hard to picture, so Watch Time compares with something longer.
    static let mostComparedCount = 300
    /// How many of the shows watched longest have an activity of their own to compare with.
    static let matchedShows = 6

    /// The numbers behind each member's daily order: FNV-1a to start from, and SplitMix64 to go on.
    enum Shuffle {
        static let offset: UInt64 = 0xCBF2_9CE4_8422_2325
        static let prime: UInt64 = 0x100_0000_01B3
        static let step: UInt64 = 0x9E37_79B9_7F4A_7C15
        static let firstShift: UInt64 = 30
        static let firstMultiplier: UInt64 = 0xBF58_476D_1CE4_E5B9
        static let secondShift: UInt64 = 27
        static let secondMultiplier: UInt64 = 0x94D0_49BB_1331_11EB
        static let lastShift: UInt64 = 31
    }
}
