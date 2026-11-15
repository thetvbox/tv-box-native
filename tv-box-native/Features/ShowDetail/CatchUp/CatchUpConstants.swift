import SwiftUI

/// Sizes, timing, and colors of Catch Me Up's Apple Intelligence glow.
enum CatchUpConstants {
    static let cornerRadius: CGFloat = 24
    static let glowWidth: CGFloat = 3
    static let glowBlur: CGFloat = 8
    static let turnSeconds = 3.0
    static let fullTurn = 360.0
    static let glow: [Color] = [.blue, .purple, .pink, .orange, .yellow, .cyan, .blue]
    static let symbol = "apple.intelligence"
    static let againSymbol = "arrow.clockwise"
}
