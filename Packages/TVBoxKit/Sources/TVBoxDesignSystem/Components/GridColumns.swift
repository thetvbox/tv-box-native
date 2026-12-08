import CoreGraphics

/// How many columns of a minimum width fit: as many as fit on a phone, kept even on a wider screen so a grid splits
/// cleanly at the open iPhone Duo's fold.
public nonisolated enum GridColumns {
    /// Up to this many, an odd count is fine anywhere; two columns already split down the middle.
    private static let unevenAllowance = 2
    /// Narrower than this is a phone held upright, which has no fold, so three posters across are fine.
    private static let foldableMinimumWidth: CGFloat = 500

    public static func count(fitting width: CGFloat, minimum: CGFloat, spacing: CGFloat) -> Int {
        let fitting = max(Int((width + spacing) / (minimum + spacing)), 1)
        guard width >= foldableMinimumWidth else { return fitting }
        return fitting > unevenAllowance && !fitting.isMultiple(of: unevenAllowance) ? fitting - 1 : fitting
    }
}
