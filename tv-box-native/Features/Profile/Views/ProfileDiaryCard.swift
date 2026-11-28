import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The last few days of the diary right on the profile, like recent activity in Fitness, with See All opening the whole diary.
struct ProfileDiaryCard: View {
    let model: ProfileModel
    let owner: ProfileOwner

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader(
                "Diary",
                seeAll: .library(owner.member, .diary, .recent),
                seeAllIdentifier: AccessibilityID.Profile.library(ProfileSection.diary.name)
            )
            VStack(alignment: .leading, spacing: 0) {
                if days.isEmpty {
                    empty
                } else {
                    ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                        if index > 0 {
                            Divider().padding(.leading, Metrics.spacingMedium)
                        }
                        dayView(day)
                    }
                }
            }
            .profileCard()
            .padding(.horizontal, Metrics.spacingMedium)
        }
    }

    /// The newest few days, then the undated episodes if nothing is dated, cut off once the card holds enough lines.
    private var days: [PreviewDay] {
        let dated = DiaryDay.group(model.diary)
            .prefix(ProfileViewConstants.diaryPreviewDays)
            .map { PreviewDay(heading: DayHeading(day: $0.day).text, entries: $0.entries) }
        let all = dated.isEmpty && !model.undatedDiary.isEmpty
            ? [PreviewDay(heading: Text("Date Unknown"), entries: model.undatedDiary)]
            : dated
        var room = ProfileViewConstants.diaryPreviewLines
        return all.compactMap { day in
            guard room > 0 else { return nil }
            let kept = Array(day.entries.prefix(room))
            room -= kept.count
            return PreviewDay(heading: day.heading, entries: kept)
        }
    }

    private func dayView(_ day: PreviewDay) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            day.heading
                .textRole(.eyebrow)
                .foregroundStyle(Palette.secondaryText)
                .accessibilityAddTraits(.isHeader)
            ForEach(day.entries) { entry in
                NavigationLink(value: owner.route(for: entry.showRoute)) {
                    HStack(spacing: Metrics.spacingSmall) {
                        DiaryRow(entry: entry)
                        Image(systemName: ProfileViewConstants.Symbol.disclosure)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Palette.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Metrics.spacingMedium)
    }

    private var empty: some View {
        CardPlaceholder(
            title: "Nothing Logged Yet",
            message: owner.isYou
                ? Text("Mark an episode watched or rate a show, and your days show up here.")
                : Text("@\(owner.member.username) hasn't logged anything yet.")
        )
    }
}

/// A day on the card: its heading and the lines it keeps.
private struct PreviewDay {
    let heading: Text
    let entries: [DiaryEntry]
}

/// A quiet note in a card where its rows would be, for a part of the profile with nothing in it yet.
struct CardPlaceholder: View {
    let title: LocalizedStringKey
    let message: Text

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(title)
                .textRole(.rowTitle)
            message
                .textRole(.rowDetail)
                .foregroundStyle(Palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Metrics.spacingMedium)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// The rounded card every part of the profile sits on, over the grouped background.
    func profileCard() -> some View {
        background(Palette.card, in: .rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    NavigationStack {
        ScrollView {
            ProfileDiaryCard(model: model, owner: PreviewSamples.owner)
        }
        .background(Palette.groupedBackground)
    }
    .task { await model.load() }
}
