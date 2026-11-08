import Foundation

/// How much of one star a rating fills.
public nonisolated enum StarFill: Equatable, Sendable {
    case empty
    case half
    case full
}

/// Ratings run from half a star to five stars in half-star steps.
public nonisolated enum RatingScale {
    /// The number of stars drawn.
    public static let starCount = Int(ShowDetailConstants.maximumRating)

    /// The rating at a point across the stars, rounded up to the next half star so the touched star always lights.
    public static func rating(atFraction fraction: Double) -> Double {
        let steps = (fraction * ShowDetailConstants.maximumRating / ShowDetailConstants.ratingStep).rounded(.up)
        return min(max(steps * ShowDetailConstants.ratingStep, ShowDetailConstants.ratingStep), ShowDetailConstants.maximumRating)
    }

    /// The rating one half star up or down, as VoiceOver's swipe adjusts it; going below half a star clears it.
    public static func adjusted(_ rating: Double?, up: Bool) -> Double? {
        let current = rating ?? 0
        let next = current + (up ? ShowDetailConstants.ratingStep : -ShowDetailConstants.ratingStep)
        guard next >= ShowDetailConstants.ratingStep else { return nil }
        return min(next, ShowDetailConstants.maximumRating)
    }

    /// How much of the star at a zero-based position the rating fills.
    public static func fill(ofStar index: Int, for rating: Double?) -> StarFill {
        let remaining = (rating ?? 0) - Double(index)
        if remaining >= 1 { return .full }
        return remaining >= ShowDetailConstants.ratingStep ? .half : .empty
    }
}
