import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// One episode's page, zooming out of its still: its dates, marking it watched, the whole synopsis, and who else watched it.
struct EpisodeSheet: View {
    let model: ShowDetailModel
    let episode: TmdbEpisode
    @State private var group: EpisodeGroupModel
    @State private var choosingDate = false
    @State private var revealed = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.hidesSpoilers) private var hidesSpoilers

    init(model: ShowDetailModel, episode: TmdbEpisode) {
        self.model = model
        self.episode = episode
        _group = State(initialValue: model.groupWatches(of: episode))
    }

    var body: some View {
        let watch = model.watches[episode.key]
        let hasAired = model.hasAired(episode)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
                    EpisodeStill(
                        episode: episode,
                        backdropPath: model.show?.backdropPath,
                        size: .w780,
                        cornerRadius: ShowDetailViewConstants.sheetStillCornerRadius,
                        isWatched: watch != nil,
                        isHidden: isHidden
                    )
                    heading(watch: watch, hasAired: hasAired)
                    if hasAired { actions(isWatched: watch != nil) }
                    synopsis
                    EpisodeGroupSection(group: group)
                }
                .padding(.horizontal, Metrics.spacingReadingInset)
                .padding(.bottom, Metrics.spacingLarge)
            }
            .navigationTitle(Text(verbatim: model.show?.name ?? ""))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .errorAlert(message: model.errorMessage, dismiss: model.dismissError)
            .sensoryFeedback(.success, trigger: model.savedMarks)
            .undoToast(model.undo)
            .sheet(isPresented: $choosingDate) {
                WatchDateSheet(title: "Watched On") { date in
                    Task { await model.markWatched(episode, on: .on(date)) }
                }
            }
        }
        .accessibilityIdentifier(AccessibilityID.ShowDetail.episodeSheet)
        .task { await group.load() }
    }

    private func heading(watch: EpisodeWatched?, hasAired: Bool) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber)")
                .font(.subheadline.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(Palette.secondaryText)
            Text(episode.name)
                .font(.title.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            details(hasAired: hasAired)
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
            if let watch {
                EpisodeFormat.watchedLine(watch)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                    .contentTransition(.opacity)
            }
        }
    }

    /// "Aired Feb 18, 2022 · 57 min", or whichever of the two is known.
    @ViewBuilder private func details(hasAired: Bool) -> some View {
        let air = EpisodeFormat.airLine(model.airDate(of: episode), hasAired: hasAired)
        let length = episode.runtime.map(EpisodeFormat.length(minutes:))
        switch (air, length) {
        case let (air?, length?): Text("\(air) · \(length)")
        case let (air?, nil): air
        case let (nil, length?): Text(verbatim: length)
        case (nil, nil): EmptyView()
        }
    }

    /// Mark Watched, or Unmark, beside a menu for a day picked on the calendar or none at all.
    private func actions(isWatched: Bool) -> some View {
        GlassEffectContainer {
            AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                markButton(isWatched: isWatched)
                    .buttonStyle(.glassProminent)
                    .tint(isWatched ? Palette.secondaryFill : Palette.prominentFill)
                Menu {
                    Button("On a Date…", systemImage: ShowsViewConstants.Symbol.calendar) { choosingDate = true }
                    Button("Date Unknown", systemImage: ShowsViewConstants.Symbol.unknownDate) {
                        Task { await model.markWatched(episode, on: .unknown) }
                    }
                } label: {
                    Label(isWatched ? "Change Date" : "Other Day", systemImage: ShowsViewConstants.Symbol.calendar)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .foregroundStyle(Palette.secondaryFillLabel)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(Palette.secondaryFill)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.episodeDate)
            }
            .controlSize(.large)
        }
    }

    private func markButton(isWatched: Bool) -> some View {
        Button {
            Task { await model.toggleWatched(episode) }
        } label: {
            Label(
                isWatched ? "Unmark" : "Mark Watched",
                systemImage: isWatched ? ShowDetailViewConstants.Symbol.unmark : ShowDetailViewConstants.Symbol.watched
            )
            .fontWeight(.semibold)
            .lineLimit(1)
            .foregroundStyle(isWatched ? Palette.secondaryFillLabel : Palette.prominentFillLabel)
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier(AccessibilityID.ShowDetail.episodeMark)
    }

    /// The whole synopsis, held behind a reveal button while it could spoil what hasn't been watched yet.
    @ViewBuilder private var synopsis: some View {
        if let overview = episode.overview, !overview.isEmpty {
            if isHidden {
                Button {
                    revealed = true
                } label: {
                    Label("Synopsis hidden to avoid spoilers. Tap to Reveal", systemImage: ShowDetailViewConstants.Symbol.spoiler)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.revealSynopsis)
            } else {
                Text(overview)
                    .font(.body)
                    .textSelection(.enabled)
            }
        } else {
            Text("No synopsis yet.")
                .font(.body)
                .italic()
                .foregroundStyle(Palette.secondaryText)
        }
    }

    /// True while spoilers are hidden and the episode comes after the next one up, until revealed.
    private var isHidden: Bool {
        guard hidesSpoilers, !revealed else { return false }
        return model.mightSpoil(episode, after: model.nextUp?.key, watched: Set(model.watches.keys))
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    Color.clear
        .sheet(isPresented: .constant(true)) {
            if let episode = model.selectedSeasonDetail?.episodes.first {
                EpisodeSheet(model: model, episode: episode)
            }
        }
        .task { await model.load() }
}
