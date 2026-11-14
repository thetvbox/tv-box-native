import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// The next episode still to air of each show in progress, soonest first.
struct ComingUpSection: View {
    let episodes: [UpcomingEpisode]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            HomeSectionHeader("Coming Up")
            VStack(spacing: 0) {
                ForEach(episodes) { upcoming in
                    NavigationLink(value: PeopleRoute.show(ShowRoute(upcoming))) {
                        row(upcoming)
                    }
                    .buttonStyle(.plain)
                    if upcoming.id != episodes.last?.id {
                        Divider()
                            .padding(.leading, Metrics.spacingMedium + HomeViewConstants.rowPosterWidth + Metrics.spacingSmall)
                    }
                }
            }
            .background(.background.secondary, in: .rect(cornerRadius: HomeViewConstants.groupCornerRadius, style: .continuous))
            .padding(.horizontal, Metrics.spacingMedium)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Home.comingUp)
        }
    }

    private func row(_ upcoming: UpcomingEpisode) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            if !typeSize.isAccessibilitySize {
                PosterImage(path: upcoming.posterPath, size: .w154, compact: true)
                    .frame(width: HomeViewConstants.rowPosterWidth)
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(upcoming.showName)
                    .font(.headline)
                EpisodeLine(episode: upcoming.episode)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                if typeSize.isAccessibilitySize { airDay(upcoming) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize { airDay(upcoming) }
        }
        .padding(.horizontal, Metrics.spacingMedium)
        .padding(.vertical, Metrics.spacingSmall)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(upcoming.showName), \(EpisodeLine.spoken(upcoming.episode)), \(AirDay(day: upcoming.day).text)"))
    }

    private func airDay(_ upcoming: UpcomingEpisode) -> some View {
        AirDay(day: upcoming.day).text
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.accent)
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.home(for: AppUser.sample().id)
    NavigationStack {
        ComingUpSection(episodes: model.upcoming)
    }
    .task { await model.load() }
}
