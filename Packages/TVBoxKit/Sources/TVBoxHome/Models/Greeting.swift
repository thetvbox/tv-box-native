import Foundation

/// The part of the day Home greets the member for.
public nonisolated enum Greeting: Equatable, Sendable {
    case lateNight
    case morning
    case afternoon
    case evening

    public init(hour: Int) {
        switch hour {
        case ..<HomeConstants.morningStartHour: self = .lateNight
        case ..<HomeConstants.afternoonStartHour: self = .morning
        case ..<HomeConstants.eveningStartHour: self = .afternoon
        default: self = .evening
        }
    }

    /// The greeting for the hour it is now on the viewer's calendar.
    public static func current(now: Date = .now, calendar: Calendar = .current) -> Greeting {
        Greeting(hour: calendar.component(.hour, from: now))
    }
}
