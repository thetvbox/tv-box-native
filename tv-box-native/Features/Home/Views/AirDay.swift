import SwiftUI

/// When an episode airs, said the way a person would: today, tomorrow, the weekday this week, or the date.
struct AirDay {
    let day: Date
    var now = Date.now
    var calendar = Calendar.current

    var text: Text {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: day)).day ?? 0
        switch days {
        case ...0: return Text("Today")
        case 1: return Text("Tomorrow")
        case ...HomeViewConstants.weekdayHorizonDays: return Text(day, format: .dateTime.weekday(.wide))
        default:
            let sameYear = calendar.isDate(day, equalTo: now, toGranularity: .year)
            return Text(day, format: sameYear ? .dateTime.month(.abbreviated).day() : .dateTime.month(.abbreviated).day().year())
        }
    }
}
