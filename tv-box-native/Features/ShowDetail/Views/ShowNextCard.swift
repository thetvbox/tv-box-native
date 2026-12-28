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
            ShowNextActions(
                model: model, step: step, onChooseDate: onChooseDate, onRewatch: onRewatch, onChangeService: onChangeService
            )
            if model.mayBePartway {
                PartwayRow(model: model)
                    .transition(.blurReplace)
            }
            if model.canCatchUp { CatchUpRow(model: model) }
            if let ask = model.ratingAsk {
                RatingAskRow(model: model, ask: ask)
                    .transition(.blurReplace)
            }
        }
        .padding(Metrics.spacingSmall)
        .background(Palette.quietFill, in: .rect(cornerRadius: ShowDetailViewConstants.nextCardCornerRadius, style: .continuous))
        .motionSensitiveAnimation(.snappy, value: step)
        .motionSensitiveAnimation(.snappy, value: model.startOffer)
        .motionSensitiveAnimation(.snappy, value: model.ratingAsk)
        .motionSensitiveAnimation(.snappy, value: model.mayBePartway)
    }

    @ViewBuilder private func summary(_ step: WatchStep) -> some View {
        switch step {
        case let .watch(episode):
            episodeButton(episode, eyebrow: model.isUnderWay ? Text("Up Next") : Text("Start Here"), detail: length(of: episode))
        case let .airs(episode, day):
            episodeButton(episode, eyebrow: Text("Coming Up"), detail: day.map { AirDay(day: $0).text } ?? Text("No date yet"))
        case .loading:
            message(Text("Finding your next episode"), detail: Text("One moment"), symbol: ShowDetailViewConstants.Symbol.play)
                .redacted(reason: .placeholder)
                .placeholderBreathing()
        case .unavailable:
            message(
                Text("Couldn't Load Your Next Episode"), detail: Text("Try again, or pick one below."),
                symbol: AppSymbols.warning, tint: Palette.secondaryText
            )
        case .caughtUp:
            message(
                Text("You're All Caught Up"), detail: Text("New episodes show up here."), symbol: ShowDetailViewConstants.Symbol.checked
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
                    // Stacked over long words at large text sizes, it would be squeezed flat first.
                    .fixedSize(horizontal: false, vertical: true)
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
        return Text(verbatim: EpisodeFormat.length(minutes: runtime))
    }

    private func message(_ title: Text, detail: Text, symbol: String, tint: Color = Palette.success) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            Image(systemName: symbol)
                .font(.title2.weight(.semibold))
                .foregroundStyle(tint)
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
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    @Previewable @Namespace var stills
    List {
        ShowNextCard(model: model, stills: stills, onOpen: { _ in }, onChooseDate: { _ in }, onRewatch: {}, onChangeService: {})
    }
    .task { await model.load() }
}
