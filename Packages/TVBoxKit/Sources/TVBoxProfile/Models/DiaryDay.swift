import Foundation
import TVBoxData

/// One day of the diary.
public nonisolated struct DiaryDay: Equatable, Sendable {
    public let day: Date
    public let entries: [DiaryEntry]

    /// The dated diary split into days, newest first.
    public static func group(_ entries: [DiaryEntry], calendar: Calendar = .current) -> [DiaryDay] {
        let grouped = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.at ?? .distantPast) }
        return grouped.keys.sorted(by: >).map { DiaryDay(day: $0, entries: grouped[$0] ?? []) }
    }
}
