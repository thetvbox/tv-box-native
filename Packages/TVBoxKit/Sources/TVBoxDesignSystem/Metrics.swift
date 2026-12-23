import SwiftUI

/// Shared sizing and spacing constants for Liquid Glass controls.
public enum Metrics {
    public static let minimumTapTarget: CGFloat = 44
    public static let controlHeight: CGFloat = 50
    public static let controlCornerRadius: CGFloat = 14
    /// The red count on a toolbar button where the system draws none.
    public static let badgeSize: CGFloat = 18
    public static let badgePadding: CGFloat = 5
    public static let badgeOffset: CGFloat = 9

    public static let spacingTiny: CGFloat = 4
    public static let spacingXSmall: CGFloat = 8
    public static let spacingSmall: CGFloat = 12
    public static let spacingMedium: CGFloat = 16
    public static let spacingLarge: CGFloat = 24
    public static let spacingExtraLarge: CGFloat = 28
    public static let spacingScreenTop: CGFloat = 36
    public static let spacingReadingInset: CGFloat = 20
    public static let spacingBullet: CGFloat = 6
    /// How far iOS 26's grouped lists set their rows and headings in from a section's edge, on every device.
    static let groupedRowInset: CGFloat = 20

    public static let chipHeight: CGFloat = 34
    /// A chip's corners once its words take more than one line, half of its usual height.
    public static let chipWrappedCornerRadius: CGFloat = 17
    public static let chipHorizontalPadding: CGFloat = 12
    public static let badgeHorizontalPadding: CGFloat = 7
    public static let badgeVerticalPadding: CGFloat = 3
    public static let pressedOpacity = 0.6
    /// How far a card shrinks under a finger.
    public static let pressedScale = 0.97
    public static let cardCornerRadius: CGFloat = 16

    public static let formMaxWidth: CGFloat = 440
    /// The widest a page's rows and text run on a big screen before it centers them, as Settings does on iPad.
    public static let readableWidth: CGFloat = 720
    /// How much bigger artwork gets on a wide screen, where tiles and posters have room to breathe.
    public static let wideArtworkScale: CGFloat = 1.5
    /// An artwork size for the screen's width: as given on a compact one, `wideArtworkScale` times it on a regular one.
    public static func artwork(_ width: CGFloat, in sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        sizeClass == .regular ? width * wideArtworkScale : width
    }

    /// The narrowest a page's area gets and still holds two columns side by side.
    public static let twoColumnMinimumWidth: CGFloat = 700

    /// A box's two opposite sides, which centered content splits the room left over between.
    public static let sides: CGFloat = 2

    public static let progressCapsuleHeight: CGFloat = 4

    /// The coloured square behind a row's symbol, the size Settings uses, and how far it grows with the text.
    public static let iconTileSize: CGFloat = 30
    public static let iconTileLargest: CGFloat = 56
    static let iconTileSymbolShare: CGFloat = 0.55
    static let iconTileCornerShare: CGFloat = 0.26
}
