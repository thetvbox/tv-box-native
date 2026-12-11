import SwiftUI

/// The nine-colour palette for `DriftingMesh`, row by row: pastel in light mode and deep in dark, under primary text at 7:1 or more.
nonisolated enum MeshPalette {
    private static let base = Color(MeshMotion.Asset.base, bundle: .module)
    private static let blue = Color(MeshMotion.Asset.blue, bundle: .module)
    private static let violet = Color(MeshMotion.Asset.violet, bundle: .module)
    private static let teal = Color(MeshMotion.Asset.teal, bundle: .module)

    /// Glow across the top, fading into the plain background.
    static let welcome: [Color] = [blue, violet, teal, base, base, base, base, base, base]

    /// Blue, violet, and teal all over, for a card that invites you into a story.
    static let story: [Color] = [violet, blue, teal, blue, violet, teal, teal, blue, violet]
}
