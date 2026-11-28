import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The diary grouped by day, newest first, with the episodes whose day nobody remembers at the end.
struct DiarySection: View {
    let model: ProfileModel
    let owner: ProfileOwner

    var body: some View {
        if model.diary.isEmpty, model.undatedDiary.isEmpty {
            Section {
                ContentUnavailableView(
                    "Nothing Logged Yet",
                    systemImage: ProfileViewConstants.Symbol.diaryEmpty,
                    description: owner.isYou
                        ? Text("Mark an episode watched or rate a show, and it'll show up here.")
                        : Text("@\(owner.member.username) hasn't logged anything yet.")
                )
            }
        } else {
            ForEach(DiaryDay.group(model.diary), id: \.day) { day in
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

    private func row(_ entry: DiaryEntry) -> some View {
        NavigationLink(value: owner.route(for: entry.showRoute)) {
            DiaryRow(entry: entry)
        }
    }
}

/// One line of the diary: the show's poster and name, what was watched in words, and any rating.
struct DiaryRow: View {
    let entry: DiaryEntry

    var body: some View {
        ShowRow(
            name: entry.showName,
            posterPath: entry.showPosterPath,
            detail: Text(DiaryLine(entry: entry).text),
            spokenDetail: Text(DiaryLine(entry: entry).spoken),
            rating: entry.rating
        )
    }
}

extension DiaryEntry {
    /// The show the line is about, to open.
    var showRoute: ShowRoute {
        ShowRoute(id: showID, name: showName, posterPath: showPosterPath)
    }
}

/// One day of the diary.
struct DiaryDay {
    let day: Date
    let entries: [DiaryEntry]

    /// The dated diary split into days, newest first.
    static func group(_ entries: [DiaryEntry], calendar: Calendar = .current) -> [DiaryDay] {
        let grouped = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.at ?? .distantPast) }
        return grouped.keys.sorted(by: >).map { DiaryDay(day: $0, entries: grouped[$0] ?? []) }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    let owner = PreviewSamples.owner
    NavigationStack {
        List { DiarySection(model: model, owner: owner) }
    }
    .task { await model.load() }
}
