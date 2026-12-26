import Foundation
import TVBoxCore

/// Whether a birthday makes someone old enough for TV Box, and how it is stored.
public nonisolated enum BirthdayRules {
    public static func isOldEnough(_ birthday: Date, now: Date = .now, calendar: Calendar = .current) -> Bool {
        guard birthday <= now else { return false }
        return calendar.dateComponents([.year], from: birthday, to: now).year.map { $0 >= AgePolicy.minimumAge } == true
    }

    /// What stops this birthday being taken, or nil when it's fine; the wheel always shows a date, so one not picked is asked for.
    public static func problem(with birthday: Date, isPicked: Bool) -> OnboardingError? {
        guard isPicked else { return .birthdayNotPicked }
        return isOldEnough(birthday) ? nil : .underMinimumAge
    }

    /// Formats the local calendar day for a Postgres `date` column.
    static func isoDay(_ date: Date) -> String {
        date.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
    }
}
