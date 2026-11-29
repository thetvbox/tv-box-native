import Foundation
import os
import TVBoxCore
import TVBoxData

extension ShowDetailModel {
    /// Where the show streams, and whether the group set that by hand.
    func loadStreaming() async {
        async let resolved = services.streaming.platforms(for: [showID], region: services.region)
        do {
            streamingOverride = try await services.overrides.fetch(showID: showID)
        } catch {
            logger.error("Streaming override failed to load: \(error.localizedDescription, privacy: .public)")
            notePartFailure(DataError.message(for: error))
        }
        provider = await resolved[showID]
    }

    /// The links that open the show in a streaming app; when they can't be read the page simply offers none.
    public func loadWatchLinks() async {
        do {
            watchLinks = try await services.guide.links(showID: showID, region: services.region)
        } catch {
            logger.error("Watch links failed to load: \(error.localizedDescription, privacy: .public)")
        }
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
            providerChoices = try await services.tmdb.allTvProviders(region: services.region)
                .filter { seen.insert($0.providerName).inserted }
                .map { ProviderChoice(id: $0.providerID, name: $0.providerName, logoPath: $0.logoPath) }
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            providerChoicesError = DataError.message(for: error)
        }
    }

    /// Sets where the show streams for the whole group.
    public func chooseProvider(_ choice: ProviderChoice) async {
        do {
            streamingOverride = try await services.overrides.set(showID: showID, provider: choice, updatedBy: user.id)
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
        provider = await services.streaming.platforms(for: [showID], region: services.region)[showID]
    }
}
