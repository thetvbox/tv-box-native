import SwiftUI
import TVBoxData

/// The words an episode's row and page share: its length, when it aired or airs, and when the member watched it.
enum EpisodeFormat {
    /// "57m" or "1h 5m", for the badge on the still.
    static func shortLength(minutes: Int) -> String {
        duration(minutes).formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }

    /// "57 min" or "1 hr, 5 min".
    static func length(minutes: Int) -> String {
        duration(minutes).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    /// "Aired Feb 18, 2022", or "Airs Friday" for one still to come, in the member's own calendar.
    static func airLine(_ airDate: String?, hasAired: Bool) -> Text? {
        guard let day = airDate.flatMap({ AirDates.day($0) }) else { return nil }
        if hasAired { return Text("Aired \(day.formatted(date: .abbreviated, time: .omitted))") }
        return Text("Airs \(AirDay(day: day).text)")
    }

    /// "Watched Mar 3, 2025", or "Watched, date unknown" when no day was noted.
    static func watchedLine(on day: Date?) -> Text {
        guard let day else { return Text("Watched, date unknown") }
        return Text("Watched \(day.formatted(date: .abbreviated, time: .omitted))")
    }

    /// "Aired Nov 5, 2026 · 50 min", or whichever of the two is known.
    static func facts(_ air: Text?, _ length: String?) -> Text? {
        switch (air, length) {
        case let (air?, length?): Text("\(air) · \(length)")
        case let (air?, nil): air
        case let (nil, length?): Text(verbatim: length)
        case (nil, nil): nil
        }
    }

    private static func duration(_ minutes: Int) -> Duration {
        .seconds(minutes * DataLimits.secondsPerMinute)
    }
}
