import SwiftUI

/// Nine-colour palettes for `DriftingMesh`, row by row: pastel in light mode and deep in dark, under primary text at 7:1 or more.
public nonisolated enum MeshPalette {
    private static let base = Color(MeshMotion.Asset.base, bundle: .module)
    private static let blue = Color(MeshMotion.Asset.blue, bundle: .module)
    private static let violet = Color(MeshMotion.Asset.violet, bundle: .module)
    private static let teal = Color(MeshMotion.Asset.teal, bundle: .module)
    private static let pink = Color(MeshMotion.Asset.pink, bundle: .module)
    private static let amber = Color(MeshMotion.Asset.amber, bundle: .module)
    private static let mint = Color(MeshMotion.Asset.mint, bundle: .module)

    /// Glow across the top, fading into the plain background.
    public static let welcome: [Color] = [blue, violet, teal, base, base, base, base, base, base]

    /// Full-screen glows for the pages of a story, used in turn so each page has its own.
    public static let stories: [[Color]] = [
        [violet, blue, pink, blue, violet, teal, pink, violet, blue],
        [teal, mint, blue, blue, teal, mint, mint, blue, teal],
        [amber, pink, violet, pink, amber, pink, violet, pink, amber],
        [blue, violet, teal, teal, blue, violet, violet, teal, blue],
        [pink, amber, amber, violet, pink, amber, blue, violet, pink],
        [mint, teal, blue, amber, mint, teal, teal, amber, mint]
    ]

    /// The story palette for a page, repeating once every palette has been used.
    public static func story(_ page: Int) -> [Color] {
        stories[page % stories.count]
    }
}
