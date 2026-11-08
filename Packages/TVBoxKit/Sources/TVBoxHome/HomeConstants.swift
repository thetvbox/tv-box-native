import Foundation

/// Timing and greeting hours of Home.
public nonisolated enum HomeConstants {
    static let staleAfterSeconds: TimeInterval = 600
    static let morningStartHour = 5
    static let afternoonStartHour = 12
    static let eveningStartHour = 18
    static let subsystem = "com.thetvbox.ios"
    static let logCategory = "home"
}
