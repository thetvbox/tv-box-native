import Foundation
import Observation
import TVBoxData

/// Year in Review: the years the member has tracked, and the one they're looking back on.
@MainActor
@Observable
public final class RecapModel: Identifiable {
    public let years: [Int]
    public private(set) var recap: YearRecap?
    @ObservationIgnored private let source: RecapSource
    @ObservationIgnored private let calendar: Calendar

    /// Opens on the latest year, worked out from rows already read so the review appears at once.
    public init(source: RecapSource, calendar: Calendar = .localGregorian) {
        self.source = source
        self.calendar = calendar
        years = RecapBuilder.years(in: source, calendar: calendar)
        recap = years.first.map { RecapBuilder.recap(year: $0, from: source, calendar: calendar) }
    }

    /// Looks back on another year the member has tracked.
    public func select(_ year: Int) {
        guard years.contains(year), year != recap?.year else { return }
        recap = RecapBuilder.recap(year: year, from: source, calendar: calendar)
    }
}
