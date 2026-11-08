import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// One episode: a checkmark to mark it watched, its number and name, when it airs or aired, its length, and a summary.
struct EpisodeRow: View {
    let episode: TmdbEpisode
    let isWatched: Bool
    let hasAired: Bool
    let airDate: String?
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Metrics.spacingSmall) {
            Button(action: onToggle) {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(isWatched ? Palette.accent : Palette.secondaryText)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(minWidth: Metrics.minimumTapTarget, minHeight: Metrics.minimumTapTarget)
            }
            .buttonStyle(.plain)
            .disabled(!hasAired)
            .accessibilityLabel(Text("Episode \(episode.episodeNumber)"))
            .accessibilityValue(isWatched ? Text("Watched") : Text("Not watched"))
            .accessibilityAddTraits(isWatched ? .isSelected : [])
            .accessibilityIdentifier(AccessibilityID.ShowDetail.episode(season: episode.seasonNumber, number: episode.episodeNumber))
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text("\(episode.episodeNumber). \(episode.name)")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(hasAired ? Color.primary : Palette.secondaryText)
                if let details {
                    details
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                }
                if let overview = episode.overview, !overview.isEmpty, hasAired {
                    Text(overview)
                        .font(.footnote)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(ShowDetailViewConstants.episodeOverviewLineLimit)
                }
            }
            .padding(.vertical, Metrics.spacingSmall)
            .accessibilityElement(children: .combine)
        }
    }

    private var symbol: String {
        if isWatched { return ShowDetailViewConstants.Symbol.watched }
        return hasAired ? ShowDetailViewConstants.Symbol.unwatched : ShowDetailViewConstants.Symbol.notAired
    }

    /// "Aired Feb 18, 2022 · 57 min", or "Airs Mar 21, 2099" for one still to come.
    private var details: Text? {
        let date = airDate.flatMap { try? Date($0, strategy: .iso8601.year().month().day()) }
        let day = date?.formatted(date: .abbreviated, time: .omitted)
        let length = episode.runtime.map { minutes in
            Duration.seconds(minutes * ShowDetailViewConstants.secondsPerMinute)
                .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
        }
        switch (day, length) {
        case let (day?, length?): return hasAired ? Text("Aired \(day) · \(length)") : Text("Airs \(day) · \(length)")
        case let (day?, nil): return hasAired ? Text("Aired \(day)") : Text("Airs \(day)")
        case let (nil, length?): return Text(verbatim: length)
        case (nil, nil): return nil
        }
    }
}
