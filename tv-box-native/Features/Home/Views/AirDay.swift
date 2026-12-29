import SwiftUI

/// When an episode airs, said the way a person would: today, tomorrow, the weekday this week, or the date.
struct AirDay {
    let day: Date
    var now = Date.now
    var calendar = Calendar.current

    private var daysAway: Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: day)).day ?? 0
    }

    /// "Wednesday, December 30", with the year only when it's far enough off to wonder which.
    var heading: Text {
        let date = Date.FormatStyle.dateTime.weekday(.wide).month(.wide).day()
        return Text(day, format: daysAway < HomeViewConstants.yearlessDays ? date : date.year())
    }

    /// How long until then: "Today", "Tomorrow", or "In 5 Days".
    var countdown: Text {
        switch daysAway {
        case ...0: Text("Today")
        case 1: Text("Tomorrow")
        default: Text("In \(daysAway) Days")
        }
    }

    var text: Text {
        switch daysAway {
        case ...0: return Text("Today")
        case 1: return Text("Tomorrow")
        case ...HomeViewConstants.weekdayHorizonDays: return Text(day, format: .dateTime.weekday(.wide))
        default:
            let sameYear = calendar.isDate(day, equalTo: now, toGranularity: .year)
            return Text(day, format: sameYear ? .dateTime.month(.abbreviated).day() : .dateTime.month(.abbreviated).day().year())
        }
    }
}
