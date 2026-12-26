import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The card's buttons: starting a new show with the rest as small glyphs beside it, then watching and marking once it's under way.
struct ShowNextActions: View {
    let model: ShowDetailModel
    let step: WatchStep
    let onChooseDate: (TmdbEpisode) -> Void
    let onRewatch: () -> Void
    let onChangeService: () -> Void

    var body: some View {
        Group {
            switch model.startOffer {
            case .startWatching:
                beginning {
                    StartButton(model: model)
                    WatchButton(model: model, isGlyph: true, onChangeService: onChangeService)
                    WatchlistButton(model: model, isGlyph: true)
                }
            case .saveForLater:
                beginning {
                    WatchlistButton(model: model)
                    WatchButton(model: model, isGlyph: true, onChangeService: onChangeService)
                }
            case nil:
                FittingRow(spacing: Metrics.spacingXSmall) {
                    WatchButton(model: model, onChangeService: onChangeService)
                    action
                }
                .transition(.blurReplace)
            }
        }
        .controlSize(.large)
    }

    /// One wide button that leads, then glyphs; the largest text gives each its words and a line of its own.
    private func beginning(@ViewBuilder _ buttons: () -> some View) -> some View {
        AdaptiveStack(
            regular: HStackLayout(spacing: Metrics.spacingXSmall),
            accessible: VStackLayout(spacing: Metrics.spacingXSmall),
            content: buttons
        )
        .transition(.blurReplace)
    }

    /// Marking the next episode watched, or once every episode has been, logging another time through.
    @ViewBuilder private var action: some View {
        if case let .watch(episode) = step {
            MarkNextButton(model: model, episode: episode) { onChooseDate(episode) }
        } else if step == .unavailable {
            Button("Try Again") { Task { await model.readSeasonInProgress() } }
                .cardAction()
                .secondaryActionStyle()
                .accessibilityIdentifier(AccessibilityID.ShowDetail.retryNextUp)
        } else if model.tracking.isFinished {
            Menu {
                WatchDateMenuItems(
                    allowsUnknown: false, onPick: { _ in Task { await model.logRewatch(on: .now) } }, onChooseDate: onRewatch
                )
            } label: {
                Label("Log Rewatch", systemImage: ShowDetailViewConstants.Symbol.rewatch)
                    .cardAction()
            }
            .secondaryActionStyle()
            .accessibilityIdentifier(AccessibilityID.ShowDetail.logRewatch)
        }
    }
}

/// Puts a new show in Continue Watching; the same spot then opens it in its service's app.
private struct StartButton: View {
    let model: ShowDetailModel
    @State private var starting = false

    var body: some View {
        Button {
            guard !starting else { return }
            Task {
                starting = true
                await model.startWatching()
                starting = false
            }
        } label: {
            Label("Start Watching", systemImage: ShowDetailViewConstants.Symbol.play)
                .cardAction()
        }
        .prominentActionStyle()
        .accessibilityHint(Text("Adds it to Continue Watching."))
        .accessibilityIdentifier(AccessibilityID.ShowDetail.start)
    }
}

/// Saves the show for later, or takes it off the watchlist: a bookmark beside Start Watching, or the whole offer before a show is out.
private struct WatchlistButton: View {
    let model: ShowDetailModel
    var isGlyph = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isOn = model.isOnWatchlist
        let isQuiet = isGlyph || isOn
        let isRound = isGlyph && !typeSize.isAccessibilitySize
        let button = Button { Task { await model.toggleWatchlist() } } label: {
            Label(
                isOn ? "On Watchlist" : "Add to Watchlist",
                systemImage: isOn ? ShowDetailViewConstants.Symbol.watchlistOn : ShowDetailViewConstants.Symbol.watchlist
            )
            .contentTransition(.symbolEffect(.replace))
            .cardAction(isGlyph: isRound)
        }
        Group {
            if isQuiet {
                button.secondaryActionStyle(shape: isRound ? .circle : .capsule)
            } else {
                button.prominentActionStyle()
            }
        }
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
            .cardAction()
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

extension View {
    /// The size and weight every button on the card shares: as wide as it's given with its words, or just its glyph in a circle.
    @ViewBuilder
    func cardAction(isGlyph: Bool = false) -> some View {
        if isGlyph {
            labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .frame(width: ShowDetailViewConstants.watchLogoSize, height: ShowDetailViewConstants.watchLogoSize)
        } else {
            labelStyle(CardLabelStyle())
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: ShowDetailViewConstants.watchLogoSize)
        }
    }
}

/// An icon close to its words in one colour, where a list would tint the icon and hold it apart.
private struct CardLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Metrics.spacingXSmall) {
            configuration.icon
            configuration.title
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    ShowNextActions(model: model, step: model.step, onChooseDate: { _ in }, onRewatch: {}, onChangeService: {})
        .padding()
        .task { await model.load() }
}
