import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The diary grouped by day, newest first, with the episodes whose day nobody remembers at the end.
struct DiarySection: View {
    let model: ProfileModel

    var body: some View {
        if model.diary.isEmpty, model.undatedDiary.isEmpty {
            Section {
                ContentUnavailableView(
                    "Nothing Logged Yet",
                    systemImage: ProfileViewConstants.Symbol.diaryEmpty,
                    description: Text("Mark an episode watched or rate a show, and it'll show up here.")
                )
            }
        } else {
            ForEach(days, id: \.day) { day in
                Section {
                    ForEach(day.entries) { entry in row(entry) }
                } header: {
                    SectionTitle(DayHeading(day: day.day).text)
                }
            }
            if !model.undatedDiary.isEmpty {
                Section {
                    ForEach(model.undatedDiary) { entry in row(entry) }
                } header: {
                    SectionTitle("Date Unknown")
                }
            }
        }
    }

    private var days: [DiaryDay] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: model.diary) { calendar.startOfDay(for: $0.at ?? .distantPast) }
        return grouped.keys.sorted(by: >).map { DiaryDay(day: $0, entries: grouped[$0] ?? []) }
    }

    private func row(_ entry: DiaryEntry) -> some View {
        NavigationLink(value: ProfileRoute.show(ShowRoute(id: entry.showID, name: entry.showName, posterPath: entry.showPosterPath))) {
            ShowRow(
                name: entry.showName,
                posterPath: entry.showPosterPath,
                detail: DiaryLine(entry: entry).text,
                spokenDetail: DiaryLine(entry: entry).spoken,
                rating: entry.rating
            )
        }
    }
}

/// One day of the diary.
private struct DiaryDay {
    let day: Date
    let entries: [DiaryEntry]
}

/// What a diary entry says happened: the episodes watched, a rating, or a rewatch, short on screen and in full words for VoiceOver.
struct DiaryLine {
    let entry: DiaryEntry

    var text: Text {
        switch entry.kind {
        case .rated: Text("Rated")
        case .rewatched: Text("Rewatched")
        case .watched: watched
        }
    }

    var spoken: Text {
        switch (entry.kind, entry.episodes) {
        case (.watched, .single(let key, let name?)):
            Text("Watched Season \(key.season), Episode \(key.episode), \(name)")
        case (.watched, .single(let key, nil)):
            Text("Watched Season \(key.season), Episode \(key.episode)")
        case (.watched, .range(let season, let first, let last)):
            Text("Watched Season \(season), Episodes \(first) to \(last)")
        case (.watched, .scattered(let season, let episodes)):
            Text("Watched Season \(season), Episodes \(episodes.map(String.init).formatted(.list(type: .and)))")
        case (.watched, .seasons(let first, let last)):
            Text("Watched Seasons \(first) to \(last)")
        default:
            text
        }
    }

    private var watched: Text {
        switch entry.episodes {
        case .single(let key, let name?):
            Text("Watched S\(key.season), E\(key.episode) · \(name)")
        case .single(let key, nil):
            Text("Watched S\(key.season), E\(key.episode)")
        case .range(let season, let first, let last):
            Text("Watched S\(season), E\(first)–\(last)")
        case .scattered(let season, let episodes):
            Text("Watched S\(season), E\(episodes.map(String.init).formatted(.list(type: .and)))")
        case .seasons(let first, let last):
            Text("Watched Seasons \(first)–\(last)")
        case .none:
            Text("Watched ^[\(entry.episodeCount ?? 0) episode](inflect: true)")
        }
    }
}

/// A diary day said plainly: Today, Yesterday, then the date, with the year only when it isn't this one.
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
