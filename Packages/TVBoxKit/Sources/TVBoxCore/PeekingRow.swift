/// How wide to make the cards of a sideways row so one is always cut off at its end, which is what says there's more.
public nonisolated enum PeekingRow {
    /// How much of the last card shows.
    private static let peek = 0.4

    /// The width closest to the ideal one that leaves a card part way off the row, or the ideal one before the row has a width.
    public static func cardWidth(near ideal: Double, in width: Double, spacing: Double) -> Double {
        guard width > ideal else { return ideal }
        let whole = max(((width + spacing) / (ideal + spacing) - peek).rounded(), 1)
        return (width - whole * spacing) / (whole + peek)
    }
}
