import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The one card the page leads with: the episode to watch next, where to watch it, marking it watched, and the story so far.
struct ShowNextCard: View {
    let model: ShowDetailModel
    let stills: Namespace.ID
    let onOpen: (TmdbEpisode) -> Void
    let onChooseDate: (TmdbEpisode) -> Void
    let onRewatch: () -> Void
    let onChangeService: () -> Void

    var body: some View {
        let step = model.step
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            summary(step)
                .id(step)
                .transition(.blurReplace)
            FittingRow(spacing: Metrics.spacingXSmall) {
                WatchButton(model: model, onChangeService: onChangeService)
                if model.isUnderWay { action(step) } else { WatchlistButton(model: model) }
            }
            .controlSize(.large)
            if model.canCatchUp { CatchUpRow(model: model) }
            if let ask = model.ratingAsk {
                RatingAskRow(model: model, ask: ask)
                    .transition(.blurReplace)
            }
        }
        .padding(Metrics.spacingSmall)
        .background(Palette.quietFill, in: .rect(cornerRadius: ShowDetailViewConstants.nextCardCornerRadius, style: .continuous))
        .motionSensitiveAnimation(.snappy, value: step)
        .motionSensitiveAnimation(.snappy, value: model.ratingAsk)
    }

    @ViewBuilder private func summary(_ step: WatchStep) -> some View {
        switch step {
        case let .watch(episode, isFirst):
            episodeButton(episode, eyebrow: isFirst ? Text("Start Here") : Text("Up Next"), detail: length(of: episode))
        case let .airs(episode, day):
            episodeButton(episode, eyebrow: Text("Coming Up"), detail: day.map { AirDay(day: $0).text } ?? Text("No date yet"))
        case .loading:
            message(Text("Finding your next episode"), detail: Text("One moment"), symbol: ShowDetailViewConstants.Symbol.play)
                .redacted(reason: .placeholder)
                .placeholderBreathing()
        case .caughtUp:
            message(
                Text("You're All Caught Up"), detail: Text("New episodes show up here."), symbol: ShowDetailViewConstants.Symbol.seasonDone
            )
        case .finished:
            message(
                Text("You Finished It"), detail: Text("All ^[\(model.tracking.totalEpisodes ?? 0) episode](inflect: true) watched"),
                symbol: ShowDetailViewConstants.Symbol.finished
            )
        case .nothingYet:
            message(Text("No Episodes Yet"), detail: Text("They'll show up here."), symbol: ShowDetailViewConstants.Symbol.notAired)
        }
    }

    private func episodeButton(_ episode: TmdbEpisode, eyebrow: Text, detail: Text?) -> some View {
        Button { onOpen(episode) } label: {
            AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                EpisodeStill(episode: episode, backdropPath: model.show?.backdropPath)
                    .frame(width: ShowDetailViewConstants.nextStillWidth)
                    .matchedTransitionSource(id: ShowDetailViewConstants.nextStillSource, in: stills)
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text("\(eyebrow) · S\(episode.seasonNumber), E\(episode.episodeNumber)")
                        .font(TextRole.eyebrow.font)
                        .textCase(.uppercase)
                        .foregroundStyle(Palette.accent)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(episode.name)
                        .textRole(.rowTitle)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                    detail
                        .textRole(.meta)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text("\(eyebrow), Season \(episode.seasonNumber), Episode \(episode.episodeNumber), \(episode.name)")
        )
        .accessibilityHint(Text("Shows the episode"))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.nextUp)
    }

    private func length(of episode: TmdbEpisode) -> Text? {
        guard let runtime = episode.runtime, runtime > 0 else { return nil }
        return Text("\(runtime) min")
    }

    private func message(_ title: Text, detail: Text, symbol: String) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            Image(systemName: symbol)
                .font(.title2.weight(.semibold))
                .foregroundStyle(Palette.success)
                .frame(minWidth: Metrics.minimumTapTarget, minHeight: Metrics.minimumTapTarget)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                title.textRole(.rowTitle)
                detail.textRole(.meta)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.standing)
    }

    /// Marking the next episode watched, or once every episode has been, logging another time through.
    @ViewBuilder private func action(_ step: WatchStep) -> some View {
        if case let .watch(episode, _) = step {
            MarkNextButton(model: model, episode: episode) { onChooseDate(episode) }
        } else if model.tracking.isFinished {
            Menu {
                WatchDateMenuItems(
                    allowsUnknown: false, onPick: { _ in Task { await model.logRewatch(on: .now) } }, onChooseDate: onRewatch
                )
            } label: {
                Label("Log Rewatch", systemImage: ShowDetailViewConstants.Symbol.rewatch)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: ShowDetailViewConstants.watchLogoSize)
            }
            .secondaryActionStyle()
            .accessibilityIdentifier(AccessibilityID.ShowDetail.logRewatch)
        }
    }
}

/// Saves a show nobody has started for later, or takes it off the watchlist.
private struct WatchlistButton: View {
    let model: ShowDetailModel

    var body: some View {
        let isOn = model.isOnWatchlist
        Button { Task { await model.toggleWatchlist() } } label: {
            HStack(spacing: Metrics.spacingBullet) {
                Image(systemName: isOn ? ShowDetailViewConstants.Symbol.watchlistOn : ShowDetailViewConstants.Symbol.watchlist)
                    .contentTransition(.symbolEffect(.replace))
                Text(isOn ? "On Watchlist" : "Watchlist")
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: ShowDetailViewConstants.watchLogoSize)
        }
        .secondaryActionStyle()
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityID.ShowDetail.watchlist)
    }
}

/// Marks the next episode watched today with a tap; hold it for another day.
private struct MarkNextButton: View {
    let model: ShowDetailModel
    let episode: TmdbEpisode
    let onChooseDate: () -> Void
    @State private var marking = false

    var body: some View {
        Menu {
            WatchDateMenuItems(onPick: { date in Task { await model.markWatched(episode, on: date) } }, onChooseDate: onChooseDate)
        } label: {
            HStack(spacing: Metrics.spacingBullet) {
                Image(systemName: marking ? ShowsViewConstants.Symbol.watched : ShowDetailViewConstants.Symbol.markNext)
                    .contentTransition(.symbolEffect(.replace))
                Text("Mark Watched")
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: ShowDetailViewConstants.watchLogoSize)
        } primaryAction: {
            guard !marking else { return }
            Task {
                marking = true
                await model.markWatched(episode, on: .now)
                marking = false
            }
        }
        .secondaryActionStyle()
        .accessibilityLabel(Text("Mark Season \(episode.seasonNumber), Episode \(episode.episodeNumber) Watched"))
        .accessibilityIdentifier(AccessibilityID.ShowDetail.markNextUp)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    @Previewable @Namespace var stills
    List {
        ShowNextCard(model: model, stills: stills, onOpen: { _ in }, onChooseDate: { _ in }, onRewatch: {}, onChangeService: {})
    }
    .task { await model.load() }
}
