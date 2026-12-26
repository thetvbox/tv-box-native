import Foundation
import TVBoxData

/// A watch date in any of the ways people and apps write one: ISO, Excel's day numbers, or words such as "March 3, 2025".
public nonisolated enum DateText {
    /// The date a cell or string means, a day alone starting where the member is; nil when it isn't one, or is before TV or still to come.
    public static func parse(_ text: String, now: Date = .now, timeZone: TimeZone = .current) -> Date? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if let serial = Double(text) {
            guard DateLimits.excelSerials.contains(serial) else { return nil }
            let inUTC = DateLimits.excelEpoch.addingTimeInterval(serial * DataLimits.secondsPerDay)
            return plausible(inUTC.addingTimeInterval(-TimeInterval(timeZone.secondsFromGMT(for: inUTC))), now: now)
        }
        if let date = iso(text, timeZone: timeZone) { return plausible(date, now: now) }
        return find(in: text, now: now)?.date
    }

    /// The first date written somewhere in a line, and where, so it can be taken out of a show's name.
    static func find(in text: String, now: Date = .now) -> (date: Date, range: Range<String.Index>)? {
        guard let detector else { return nil }
        let whole = NSRange(text.startIndex..., in: text)
        for match in detector.matches(in: text, range: whole) {
            guard let date = match.date.flatMap({ plausible($0, now: now) }), let range = Range(match.range, in: text) else { continue }
            return (date, range)
        }
        return nil
    }

    private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)

    /// "2026-07-11", "2026-07-11 10:41:08", or a full ISO 8601 time.
    private static func iso(_ text: String, timeZone: TimeZone) -> Date? {
        let normalized = text.replacing(" ", with: "T")
        if let date = try? Date(normalized, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)) { return date }
        if let date = try? Date(normalized, strategy: .iso8601) { return date }
        if let date = try? Date(normalized + DateLimits.utc, strategy: .iso8601) { return date }
        return try? Date(text, strategy: Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day().dateSeparator(.dash))
    }

    private static func plausible(_ date: Date, now: Date) -> Date? {
        date >= DateLimits.earliest && date <= now ? date : nil
    }
}

private nonisolated enum DateLimits {
    /// Excel counts days from the end of 1899; these numbers cover 1955 to 2118.
    static let fewestSerial = 20_000.0
    static let mostSerial = 80_000.0
    static let excelSerials = fewestSerial ... mostSerial
    static let excelEpochSeconds: TimeInterval = -2_209_161_600
    static let excelEpoch = Date(timeIntervalSince1970: excelEpochSeconds)
    /// Nothing anyone logs was watched before 1950.
    static let earliestSeconds: TimeInterval = -631_152_000
    static let earliest = Date(timeIntervalSince1970: earliestSeconds)
    static let utc = "Z"
}
