import SwiftUI

/// A day said plainly: Today, Yesterday, then the date, with the year only when it isn't this one.
struct DayHeading {
    let day: Date
    var calendar = Calendar.current
    var now = Date.now

    var text: Text {
        if calendar.isDateInToday(day) { return Text("Today") }
        if calendar.isDateInYesterday(day) { return Text("Yesterday") }
        let sameYear = calendar.isDate(day, equalTo: now, toGranularity: .year)
        return Text(day, format: sameYear ? .dateTime.weekday(.wide).month(.wide).day() : .dateTime.month(.wide).day().year())
    }
}
