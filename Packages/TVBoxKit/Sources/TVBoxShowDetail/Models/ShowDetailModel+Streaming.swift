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

    /// Every provider in the member's region, most popular first, to pick the right one from.
    public func loadProviderChoices() async {
        guard providerChoices.isEmpty else { return }
        providerChoicesError = nil
        do {
            let region = services.region
            providerChoices = try await services.tmdb.allTvProviders(region: region)
                .sorted { $0.priority(in: region) < $1.priority(in: region) }
                .map { ProviderChoice(id: $0.providerID, name: $0.providerName, logoPath: $0.logoPath) }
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
