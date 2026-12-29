import Foundation
import os
import TVBoxCore
import TVBoxData

extension ShowDetailModel {
    /// Where the show streams, and whether the group set that by hand.
    func loadStreaming() async {
        async let answered = readProvider()
        do {
            streamingOverride = try await services.overrides.fetch(showID: showID)
        } catch {
            logger.error("Streaming override failed to load: \(error.localizedDescription, privacy: .public)")
            notePartFailure(DataError.message(for: error))
        }
        if await !answered { notePartFailure(nil) }
        providerRead = true
    }

    /// Reads where the season in progress streams, else the show, keeping what's known if TMDB can't be asked; false when it couldn't.
    @discardableResult
    func readProvider() async -> Bool {
        let found = await services.streaming.lookup([showID], region: services.region)
        guard found.names[showID] != nil else { return false }
        let season = realSeasons.count > 1 ? progress?.currentSeasonNumber : nil
        let ofSeason = await services.streaming.seasonPlatforms(for: season.map { [showID: $0] } ?? [:], region: services.region)
        provider = ofSeason[showID] ?? found.badges[showID]
        return true
    }

    /// The links that open the show in a streaming app; when they can't be read the page simply offers none.
    public func loadWatchLinks() async {
        do {
            watchLinks = try await services.guide.links(showID: showID, region: services.region)
        } catch {
            logger.error("Watch links failed to load: \(error.localizedDescription, privacy: .public)")
        }
        if !Task.isCancelled { linksRead = true }
    }

    /// Where to Watch in one answer that is only ever given once, so the card never says one thing and then another.
    public var watchOffer: WatchOffer {
        guard providerRead else { return .loading }
        if let provider {
            let link = watchLink.map(WatchOffer.Link.ready) ?? (linksRead ? .missing : .loading)
            return .service(name: ServiceName.display(provider.name), logoPath: provider.logoPath, link: link)
        }
        guard linksRead else { return .loading }
        return watchLink.map { .service(name: $0.name, logoPath: nil, link: .ready($0)) } ?? .nowhere
    }

    /// The link that opens the show in the app of the service it streams on; none when that service has no link.
    public var watchLink: WatchLink? {
        WatchLink.matching(watchLinks, streamingOn: provider?.name)
    }

    /// Every provider in the member's region, most popular first, to pick the right one from.
    public func loadProviderChoices() async {
        guard providerChoices == nil else { return }
        providerChoicesError = nil
        do {
            var seen = Set<String>()
            let offered = try await services.tmdb.allTvProviders(region: services.region).filter { seen.insert($0.providerName).inserted }
            providerChoices = offered.map(Self.choice)
            popularChoices = ServiceName.leading(offered, limit: ShowDetailConstants.popularChoices).map(Self.choice)
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            providerChoicesError = DataError.message(for: error)
        }
    }

    private static func choice(_ item: TmdbProviderListItem) -> ProviderChoice {
        ProviderChoice(id: item.providerID, name: item.providerName, logoPath: item.logoPath)
    }

    /// Sets where the show streams for the whole group.
    public func chooseProvider(_ choice: ProviderChoice) async {
        do {
            streamingOverride = try await services.overrides.set(showID: showID, provider: choice, memberID: user.id)
            await refreshProvider()
        } catch {
            errorMessage = DataError.message(for: error)
        }
    }

    /// Goes back to working out where the show streams from TMDB.
    public func clearProvider() async {
        do {
            try await services.overrides.clear(showID: showID)
            streamingOverride = nil
            await refreshProvider()
        } catch {
            errorMessage = DataError.message(for: error)
        }
    }

    private func refreshProvider() async {
        await services.streaming.invalidate(showID: showID)
        if await !readProvider() { notePartFailure(nil) }
    }
}
