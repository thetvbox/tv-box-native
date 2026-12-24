import Foundation

/// Finds the day or year each date falls in, asking the calendar only when a date leaves the last one, which history in order rarely does.
public nonisolated struct CalendarPeriods {
    private let component: Calendar.Component
    private let calendar: Calendar
    private var current: DateInterval?

    public init(of component: Calendar.Component, calendar: Calendar) {
        self.component = component
        self.calendar = calendar
    }

    /// When the period holding `date` starts.
    public mutating func start(for date: Date) -> Date {
        if let current, current.start <= date, date < current.end { return current.start }
        current = calendar.dateInterval(of: component, for: date)
        return current?.start ?? date
    }
}
