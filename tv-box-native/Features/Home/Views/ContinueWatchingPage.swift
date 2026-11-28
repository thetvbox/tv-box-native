import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// Every show with an episode waiting on one page, as rows with their checks, for when Continue Watching runs long.
struct ContinueWatchingPage: View {
    let model: HomeModel
    let data: DataServices
    @State private var datePrompt: UpNextCard?
    @Namespace private var zoom
    @Environment(\.peopleStack) private var stack
    @Environment(\.openURL) private var openURL

    var body: some View {
        List {
            ForEach(model.continueWatching) { card in
                UpNextRow(card: card, zoom: zoom, actions: actions)
            }
        }
        .navigationTitle("Continue Watching")
        .navigationBarTitleDisplayMode(.large)
        .accessibilityIdentifier(AccessibilityID.Home.continueWatchingPage)
        .overlay {
            if model.continueWatching.isEmpty {
                ContentUnavailableView(
                    "All Caught Up",
                    systemImage: HomeViewConstants.Symbol.empty,
                    description: Text("Shows with an episode waiting show up here.")
                )
            }
        }
        .refreshable { await model.refresh() }
        .motionSensitiveAnimation(.snappy, value: model.continueWatching.map(\.id))
        .sheet(item: $datePrompt) { card in
            WatchDateSheet(title: "Watched On") { date in
                Task { await model.markNextWatched(showID: card.id, on: .on(date)) }
            }
        }
        .sensoryFeedback(.success, trigger: model.markedCount)
        .undoToast(model.undo)
    }

    private var actions: UpNextActions {
        .home(model: model, data: data, openURL: openURL) { card in
            stack?.open(.show(ShowRoute(card)))
        } chooseDate: { card in
            datePrompt = card
        }
    }
}

extension UpNextActions {
    /// What a show in progress can do on Home and Continue Watching's page; Play opens the service's app, or else the show.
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
                    if let link = WatchLink.preferred(links, streamingOn: card.provider?.name) {
                        openURL(link.playURL)
                    } else {
                        open(card)
                    }
                }
            },
            hide: { showID in Task { await model.hide(showID: showID) } }
        )
    }
}
