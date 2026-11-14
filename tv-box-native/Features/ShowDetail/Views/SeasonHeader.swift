import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The season picker, the member's rating of that season, and marking the whole season watched or unwatched.
struct SeasonHeader: View {
    let model: ShowDetailModel
    let onChooseDate: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HStack {
                picker
                Spacer()
                menu
            }
            if let number = model.selectedSeason {
                HStack(spacing: Metrics.spacingSmall) {
                    Text("Rate this season")
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                    StarRatingControl(
                        label: Text("Season \(number) rating"),
                        rating: model.seasonRatings[number]?.rating,
                        font: .body
                    ) { rating in
                        Task { await model.rateSeason(number, rating: rating) }
                    }
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonRating)
                }
            }
        }
    }

    private var picker: some View {
        Picker("Season", selection: selection) {
            ForEach(model.realSeasons) { season in
                Text(season.name).tag(Optional(season.seasonNumber))
            }
        }
        .pickerStyle(.menu)
        .font(.headline)
        .buttonStyle(.glass)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonPicker)
    }

    private var selection: Binding<Int?> {
        Binding {
            model.selectedSeason
        } set: { number in
            guard let number else { return }
            Task { await model.selectSeason(number) }
        }
    }

    private var menu: some View {
        Menu {
            Menu {
                WatchDateMenuItems(onPick: { date in Task { await model.markSeasonWatched(on: date) } }, onChooseDate: onChooseDate)
            } label: {
                Label("Mark Season Watched", systemImage: ShowDetailViewConstants.Symbol.markAll)
            }
            Button("Unmark Season", systemImage: ShowDetailViewConstants.Symbol.unmark, role: .destructive) {
                Task { await model.unmarkSeason() }
            }
        } label: {
            Label("Season Actions", systemImage: ShowDetailViewConstants.Symbol.more)
                .labelStyle(.iconOnly)
        }
        .buttonStyle(.glass)
        .disabled(model.selectedSeasonDetail == nil)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonMenu)
    }
}

#Preview {
    @Previewable @State var model = ShowDetailModel(
        showID: OfflineConstants.Watching.severance,
        user: AppUser.sample(),
        library: AppEnvironment(mode: .uiTest(.watching)).data.members.library(for: AppUser.sample().id),
        services: AppEnvironment(mode: .uiTest(.watching)).data.showDetail
    )
    List { SeasonHeader(model: model) {} }
    .task { await model.load() }
}
