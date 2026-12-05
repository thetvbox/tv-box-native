import CoreGraphics

/// How many columns of a minimum width fit, kept even past two so a grid splits cleanly at the open iPhone Duo's fold.
public nonisolated enum GridColumns {
    /// Up to this many, an odd count is fine; a phone's two columns already split down the middle.
    private static let unevenAllowance = 2

    public static func count(fitting width: CGFloat, minimum: CGFloat, spacing: CGFloat) -> Int {
        let fitting = max(Int((width + spacing) / (minimum + spacing)), 1)
        return fitting > unevenAllowance && !fitting.isMultiple(of: unevenAllowance) ? fitting - 1 : fitting
    }
}
