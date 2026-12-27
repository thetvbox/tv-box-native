import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// What a show in progress can do: mark its episode, ask for the day it was watched, open the show, play it, or leave Home.
struct UpNextActions {
    let mark: (Int, WatchDate) async -> Void
    let chooseDate: (UpNextCard) -> Void
    let open: (UpNextCard) -> Void
    /// Opens the show in its streaming app, which picks up where the member left off.
    let play: (UpNextCard) -> Void
    let hide: (Int) -> Void
    /// Asks where someone already is in a show they've just started.
    var sayWhere: (UpNextCard) -> Void = { _ in }
}

/// A show's long-press menu on Home: mark the episode now, on a day, or on a day unknown, open the show, or leave Up Next.
struct UpNextMenu: View {
    let card: UpNextCard
    let actions: UpNextActions

    var body: some View {
        if let episode = card.readyEpisode {
            Button {
                Task { await actions.mark(card.id, .now) }
            } label: {
                Label {
                    Text("Mark S\(episode.seasonNumber), E\(episode.episodeNumber) Watched")
                } icon: {
                    Image(systemName: ShowsViewConstants.Symbol.watched)
                }
            }
            Button("Watched On…", systemImage: ShowsViewConstants.Symbol.calendar) { actions.chooseDate(card) }
            Button("Watched, Date Unknown", systemImage: ShowsViewConstants.Symbol.unknownDate) {
                Task { await actions.mark(card.id, .unknown) }
            }
        }
        if card.mayBePartway {
            Button("Already Partway Through?", systemImage: ShowDetailViewConstants.Symbol.partway) { actions.sayWhere(card) }
        }
        if let provider = card.provider {
            Button("Play on \(provider.name)", systemImage: HomeViewConstants.Symbol.play) { actions.play(card) }
        }
        Button("Go to Show", systemImage: HomeViewConstants.Symbol.openShow) { actions.open(card) }
        Divider()
        Button("Remove from Continue Watching", systemImage: HomeViewConstants.Symbol.hide, role: .destructive) {
            actions.hide(card.id)
        }
    }
}

extension UpNextActions {
    /// What a show in progress can do on Home; Play opens the service's app, or else the show.
    @MainActor
    static func home(
        model: HomeModel,
        data: DataServices,
        openURL: OpenURLAction,
        open: @escaping (UpNextCard) -> Void,
        chooseDate: @escaping (UpNextCard) -> Void
    ) -> UpNextActions {
        UpNextActions(
            mark: { showID, date in await model.markNextWatched(showID: showID, on: date) },
            chooseDate: chooseDate,
            open: open,
            play: { card in
                Task {
                    let links = (try? await data.guide.links(showID: card.id, region: data.region)) ?? []
                    WatchLink.preferred(links, streamingOn: card.provider?.name).map { openURL($0.playURL) } ?? open(card)
                }
            },
            hide: { showID in Task { await model.hide(showID: showID) } }
        )
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    let actions = UpNextActions(mark: { _, _ in }, chooseDate: { _ in }, open: { _ in }, play: { _ in }, hide: { _ in })
    List(model.cards) { card in
        Menu(card.name) { UpNextMenu(card: card, actions: actions) }
    }
    .task { await model.load() }
}
