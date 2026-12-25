import SwiftUI

/// Nine-colour palettes for the meshes, row by row from the top left.
public nonisolated enum MeshPalette {
    private static let base = Color(MeshMotion.Asset.base, bundle: .module)
    private static let blue = Color(MeshMotion.Asset.blue, bundle: .module)
    private static let violet = Color(MeshMotion.Asset.violet, bundle: .module)
    private static let teal = Color(MeshMotion.Asset.teal, bundle: .module)

    /// Pastel in light mode and deep in dark, under primary text at 7:1 or more. Glow across the top, fading into the plain background.
    static let welcome: [Color] = [blue, violet, teal, base, base, base, base, base, base]

    private static let indigo = Color(MeshMotion.Asset.nightIndigo, bundle: .module)
    private static let nightViolet = Color(MeshMotion.Asset.nightViolet, bundle: .module)
    private static let magenta = Color(MeshMotion.Asset.nightMagenta, bundle: .module)
    private static let nightBlue = Color(MeshMotion.Asset.nightBlue, bundle: .module)
    private static let nightTeal = Color(MeshMotion.Asset.nightTeal, bundle: .module)

    /// A TV's light in a dark room, the same in both appearances and deep enough for white text everywhere.
    public static let night: [Color] = [
        indigo, nightViolet, magenta, nightBlue, Palette.night, nightViolet, nightTeal, indigo, Palette.night
    ]
}
