import Testing
import TVBoxData

struct WatchHoursTests {
    @Test(arguments: [(0, 0), (29, 0), (30, 1), (89, 1), (3_000, 50)])
    func minutesRoundToTheNearestHour(minutes: Int, hours: Int) {
        #expect(WatchHours.rounded(minutes: minutes) == hours)
    }
}
