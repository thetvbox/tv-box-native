/// Minutes watched as the whole hours every page and widget shows.
public nonisolated enum WatchHours {
    private static let minutesPerHour = 60.0

    /// Rounded to the nearest hour.
    public static func rounded(minutes: Int) -> Int {
        Int((Double(minutes) / minutesPerHour).rounded())
    }
}
