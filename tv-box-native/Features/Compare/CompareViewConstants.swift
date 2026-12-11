import Foundation
import TVBoxData

/// Sizes, chart scales, and SF Symbols of Compare.
enum CompareViewConstants {
    static let percent = 100
    static let monogramSize: CGFloat = 72
    static let monogramOverlap: CGFloat = 16
    static let ringWidth: CGFloat = 3
    static let rowPosterWidth: CGFloat = 44
    static let chartHeight: CGFloat = 140
    static let chartPadding = 0.3
    static let starDomain = (DataLimits.ratingStep - chartPadding)...(DataLimits.maximumRating + chartPadding)
    static let axisStars = Array(stride(from: 1.0, through: DataLimits.maximumRating, by: 1.0))
    /// Each person's bar is 40% of a half-star step wide, the two meeting at the rating.
    static let barWidth = 0.2
    static let barCornerRadius: CGFloat = 3
    static let overlapHeight: CGFloat = 20
    static let overlapRow = "overlap"
    static let legendDot: CGFloat = 10
    static let genreRowHeight: CGFloat = 52
    /// The rows the genre chart holds while it loads, as many as it shows at most.
    static let placeholderGenreRows: CGFloat = 6
    static let shareTickStep = 0.25
    static let shareTicks = Array(stride(from: 0.0, through: 1.0, by: shareTickStep))

    enum Symbol {
        static let noOverlap = "circle.dashed"
    }
}
