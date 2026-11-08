import Foundation
import Testing
import TVBoxShowDetail

struct ShowTrackingTests {
    private func tracking(
        total: Int? = 10,
        watched: Int = 0,
        started: Bool = false,
        dismissed: Bool = false,
        dropped: Bool = false
    ) -> ShowTracking {
        ShowTracking(totalEpisodes: total, watchedCount: watched, isStarted: started, isDismissed: dismissed, isDropped: dropped)
    }

    @Test func aStartedOrWatchedShowIsNowWatchingUntilHiddenDroppedOrFinished() {
        #expect(tracking(started: true).isNowWatching)
        #expect(tracking(watched: 3).isNowWatching)
        #expect(!tracking().isNowWatching)
        #expect(!tracking(watched: 3, dismissed: true).isNowWatching)
        #expect(!tracking(watched: 3, dropped: true).isNowWatching)
        #expect(!tracking(watched: 10).isNowWatching)
    }

    @Test func aShowIsFinishedOnlyWhenItHasEpisodesAndAllAreWatched() {
        #expect(tracking(watched: 10).isFinished)
        #expect(tracking(watched: 12).isFinished)
        #expect(!tracking(watched: 9).isFinished)
        #expect(!tracking(total: nil, watched: 4).isFinished)
        #expect(!tracking(total: 0).isFinished)
    }

    @Test func nowWatchingNeedsEpisodesLeftToWatch() {
        #expect(tracking().canTrackNowWatching)
        #expect(!tracking(total: nil).canTrackNowWatching)
        #expect(!tracking(total: 0).canTrackNowWatching)
        #expect(!tracking(watched: 10).canTrackNowWatching)
    }

    @Test func onlyAShowBeingWatchedOrAlreadyDroppedCanBeDropped() {
        #expect(tracking(started: true).canDrop)
        #expect(tracking(watched: 1).canDrop)
        #expect(tracking(dropped: true).canDrop)
        #expect(!tracking().canDrop)
        #expect(!tracking(watched: 10).canDrop)
    }
}
