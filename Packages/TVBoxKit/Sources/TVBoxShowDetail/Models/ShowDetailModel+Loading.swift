import Foundation
import os
import TVBoxData

/// Reading everything the page shows.
extension ShowDetailModel {
    /// Loads the page the first time it's on screen, leaving it alone when it's come back to.
    public func loadOnce() async {
        guard !hasLoaded else { return }
        hasLoaded = true
        await load()
        if Task.isCancelled { hasLoaded = false }
    }

    /// Loads the show, each part on its own so no slow one holds up another; a cancelled load starts over next time.
    public func load() async {
        // A page that opened finished stays on screen while it's read again.
        let isFresh = phase != .loaded
        if isFresh { phase = .loading }
        loadError = nil
        partError = nil
        async let progressRead: Void = loadProgress()
        async let ratingsRead: Void = loadRatings()
        do {
            show = try await services.catalog.showDetail(id: showID)
        } catch where DataError.isCancellation(error) {
            if isFresh { phase = .idle }
            return
        } catch {
            loadError = DataError.message(for: error)
            phase.fail()
            if !isFresh { notePartFailure(loadError) }
            return
        }
        async let scoresRead: Void = loadScores()
        async let datesRead: Void = loadAirDates()
        await progressRead
        openSeason()
        phase = .loaded
        let opening = selectedSeason
        await withDiscardingTaskGroup { group in
            if let opening { group.addTask { await self.loadSeason(opening) } }
            group.addTask { await self.loadLogo() }
            group.addTask { await self.loadStatuses() }
            group.addTask { await self.loadStreaming() }
            group.addTask { await self.loadLists() }
            group.addTask { await self.syncSeasonSplits() }
        }
        _ = await (scoresRead, datesRead, ratingsRead)
        if Task.isCancelled {
            if isFresh { phase = .idle }
        } else {
            await finishWhatWasTapped()
        }
    }

    /// Reads the season in progress when it changes, such as after the last episode of one is marked, so the next is there to watch.
    public func readSeasonInProgress() async {
        guard phase == .loaded, let current = progress?.currentSeasonNumber, seasonDetails[current] == nil else { return }
        await loadSeason(current)
        await readProvider()
    }

    /// Loads again whatever part of the page failed, leaving what already loaded alone.
    public func retryParts() async {
        partError = nil
        await withDiscardingTaskGroup { group in
            group.addTask { await self.loadProgress() }
            group.addTask { await self.loadStatuses() }
            group.addTask { await self.loadRatings() }
            group.addTask { await self.loadStreaming() }
        }
    }

    /// The member's watched episodes for this show, kept when another screen already loaded them.
    func loadProgress() async {
        guard library.watched.phase(forShow: showID) != .loaded else { return }
        await library.watched.load(showID: showID)
        if library.watched.phase(forShow: showID) == .failed {
            notePartFailure(library.watched.errorMessage)
        }
    }

    /// Keeps the first part failure's message, since one retry reloads them all.
    func notePartFailure(_ message: String?) {
        guard partError == nil, !Task.isCancelled else { return }
        partError = message ?? String(localized: "Some of this show didn't load.", bundle: .module)
    }

    /// Shows a season, loading its episodes the first time.
    public func selectSeason(_ number: Int) async {
        selectedSeason = number
        guard seasonDetails[number] == nil else { return }
        await loadSeason(number)
    }

    func loadSeason(_ number: Int) async {
        seasonErrors[number] = nil
        do {
            seasonDetails[number] = try await services.catalog.seasonDetail(showID: showID, seasonNumber: number)
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            seasonErrors[number] = DataError.message(for: error)
        }
    }

    /// Records season splits TVmaze shows but the group hasn't yet, then reopens the show in the streamer's new numbering.
    func syncSeasonSplits() async {
        do {
            guard try await services.catalog.syncSeasonSplits(showID: showID) else { return }
            show = try await services.catalog.showDetail(id: showID)
            seasonDetails = [:]
            await library.watched.load(showID: showID)
            await library.seasonRatings.load()
            let opening = progress?.currentSeasonNumber ?? realSeasons.first?.seasonNumber
            selectedSeason = opening
            if let opening { await loadSeason(opening) }
        } catch {
            logger.error("Season splits failed to sync: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func loadStatuses() async {
        await library.loadStatuses()
        if let message = library.statusError { notePartFailure(message) }
    }

    private func loadLogo() async {
        if let found = await services.catalog.titleLogo(showID: showID) { logo = found }
    }

    private func loadScores() async {
        guard let show else { return }
        let scores = await services.scores.read(show)
        guard !Task.isCancelled else { return }
        externalRatings = scores
        scoresRead = true
    }

    private func loadAirDates() async {
        let read = await services.tvmaze.schedule(imdbID: show?.externalIDs?.imdbID)
        if !Task.isCancelled { schedule = read }
    }

    private func loadRatings() async {
        if library.follows.phase.needsLoad { await library.follows.load() }
        do {
            groupRatings = try await services.groupRatings.read(showID: showID)
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            logger.error("Show ratings failed to load: \(error.localizedDescription, privacy: .public)")
            notePartFailure(DataError.message(for: error))
        }
    }
}
