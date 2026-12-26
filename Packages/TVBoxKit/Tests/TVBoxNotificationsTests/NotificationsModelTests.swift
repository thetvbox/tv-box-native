import Foundation
import Synchronization
import Testing
@testable import TVBoxNotifications
import TVBoxTestSupport

@MainActor
struct NotificationsModelTests {
    private let userID = UUID()
    private let openedAt = Date(timeIntervalSince1970: 1_800_000_000)

    private func makeModel(_ backend: FakeNotificationsBackend, badge: FakeBadge = FakeBadge()) -> NotificationsModel {
        let fixedNow = openedAt
        return NotificationsModel(backend: backend, badge: badge, now: { fixedNow })
    }

    @Test func theUnseenCountReachesTheBellAndTheAppBadge() async {
        let badge = FakeBadge()
        let model = makeModel(FakeNotificationsBackend(unseen: 3), badge: badge)

        await model.refreshCount(userID: userID)

        #expect(model.unseenCount == 3)
        #expect(badge.counts == [3])
    }

    @Test func aFailedCountKeepsTheLastOne() async {
        let backend = FakeNotificationsBackend(unseen: 2)
        let model = makeModel(backend)
        await model.refreshCount(userID: userID)
        backend.failure = TestError()

        await model.refreshCount(userID: userID)

        #expect(model.unseenCount == 2)
    }

    @Test func openingLoadsTheListMarksItSeenAndClearsOldOnes() async {
        let backend = FakeNotificationsBackend(unseen: 2, items: [notification()])
        let badge = FakeBadge()
        let model = makeModel(backend, badge: badge)
        await model.refreshCount(userID: userID)

        await model.open(userID: userID)

        #expect(model.items.count == 1)
        #expect(model.unseenCount == 0)
        #expect(badge.counts == [2, 0])
        #expect(backend.seenAt == openedAt)
        #expect(backend.deletedBefore == openedAt.addingTimeInterval(-NotificationsConstants.staleSeenInterval))
        #expect(backend.fetchLimit == NotificationsConstants.fetchLimit)
        #expect(model.hasLoaded)
        #expect(model.errorMessage == nil)
    }

    @Test func aFailedOpenSaysSoAndKeepsTheCount() async {
        let backend = FakeNotificationsBackend(unseen: 2)
        let model = makeModel(backend)
        await model.refreshCount(userID: userID)
        backend.failure = TestError()

        await model.open(userID: userID)

        #expect(model.errorMessage != nil)
        #expect(model.unseenCount == 2)
        #expect(!model.hasLoaded)
    }

    @Test func aListThatCannotBeMarkedSeenStillShowsAndKeepsItsDots() async {
        let backend = FakeNotificationsBackend(unseen: 1, items: [notification()])
        backend.markFails = true
        let model = makeModel(backend)
        await model.refreshCount(userID: userID)

        await model.open(userID: userID)

        #expect(model.items.count == 1)
        #expect(model.errorMessage == nil)
        #expect(model.unseenCount == 1)
    }

    @Test func aFailedReloadKeepsTheListAlreadyShown() async {
        let backend = FakeNotificationsBackend(unseen: 0, items: [notification()])
        let model = makeModel(backend)
        await model.open(userID: userID)
        backend.failure = TestError()

        await model.open(userID: userID)

        #expect(model.items.count == 1)
        #expect(model.errorMessage == nil)
        #expect(model.refreshError != nil)
        model.dismissRefreshError()
        #expect(model.refreshError == nil)
    }

    @Test func aCountThatArrivesAfterOpeningIsDropped() async {
        let gate = AsyncGate()
        let backend = FakeNotificationsBackend(unseen: 4, countGate: gate)
        let model = makeModel(backend)

        async let refresh: Void = model.refreshCount(userID: userID)
        await gate.arrival()
        await model.open(userID: userID)
        await gate.open()
        await refresh

        #expect(model.unseenCount == 0)
    }

    @Test func resettingClearsEverything() async {
        let badge = FakeBadge()
        let model = makeModel(FakeNotificationsBackend(unseen: 1, items: [notification()]), badge: badge)
        await model.open(userID: userID)
        await model.refreshCount(userID: userID)

        await model.reset()

        #expect(model.items.isEmpty)
        #expect(model.unseenCount == 0)
        #expect(badge.counts.last == 0)
    }

    @Test func theListIsSplitIntoDays() async {
        let model = makeModel(FakeNotificationsBackend(unseen: 1, items: [notification()]))
        await model.open(userID: userID)

        #expect(model.days.flatMap(\.items).count == 1)
    }

    @Test func deletingOneTakesItOffTheList() async {
        let first = notification()
        let backend = FakeNotificationsBackend(unseen: 0, items: [first, notification()])
        let model = makeModel(backend)
        await model.open(userID: userID)

        await model.delete(first, userID: userID)

        #expect(model.items.count == 1)
        #expect(!model.items.contains(first))
        #expect(backend.deletedIDs == [first.id])
        #expect(model.changeError == nil)
    }

    @Test func clearingAllEmptiesTheListAndTheBadge() async {
        let badge = FakeBadge()
        let backend = FakeNotificationsBackend(unseen: 0, items: [notification(), notification()])
        let model = makeModel(backend, badge: badge)
        await model.open(userID: userID)

        await model.clearAll(userID: userID)

        #expect(model.items.isEmpty)
        #expect(backend.deletedIDs.count == 2)
        #expect(badge.counts.last == 0)
    }

    @Test func aFailedDeleteOrClearPutsTheNotificationsBackAndSaysSo() async {
        let first = notification()
        let backend = FakeNotificationsBackend(unseen: 0, items: [first])
        let model = makeModel(backend)
        await model.open(userID: userID)
        backend.deletesFail = true

        await model.delete(first, userID: userID)
        #expect(model.items == [first])
        #expect(model.changeError != nil)
        model.dismissChangeError()
        #expect(model.changeError == nil)

        await model.clearAll(userID: userID)
        #expect(model.items == [first])
        #expect(model.changeError != nil)
    }

    private func notification() -> AppNotification {
        AppNotification(id: UUID(), userID: userID, actorID: UUID(), actorUsername: "ada", kind: .follow, createdAt: openedAt)
    }

    @Test func aReadCutShortSaysNothingWentWrong() async {
        let backend = FakeNotificationsBackend(unseen: 1)
        backend.failure = CancellationError()
        let model = makeModel(backend)

        await model.open(userID: userID)

        #expect(!model.hasLoaded)
        #expect(model.errorMessage == nil)
    }
}

private final class FakeNotificationsBackend: NotificationsBackend {
    private struct State {
        var unseen: Int
        var items: [AppNotification]
        var failure: (any Error)?
        var markFails = false
        var seenAt: Date?
        var deletedBefore: Date?
        var deletedIDs: [UUID] = []
        var deletesFail = false
        var fetchLimit: Int?
    }

    private let state: Mutex<State>
    private let countGate: AsyncGate?

    init(unseen: Int, items: [AppNotification] = [], countGate: AsyncGate? = nil) {
        state = Mutex(State(unseen: unseen, items: items))
        self.countGate = countGate
    }

    var failure: (any Error)? {
        get { state.withLock { $0.failure } }
        set { state.withLock { $0.failure = newValue } }
    }

    var markFails: Bool {
        get { state.withLock { $0.markFails } }
        set { state.withLock { $0.markFails = newValue } }
    }

    var deletesFail: Bool {
        get { state.withLock { $0.deletesFail } }
        set { state.withLock { $0.deletesFail = newValue } }
    }

    var deletedIDs: [UUID] { state.withLock { $0.deletedIDs } }
    var seenAt: Date? { state.withLock { $0.seenAt } }
    var deletedBefore: Date? { state.withLock { $0.deletedBefore } }
    var fetchLimit: Int? { state.withLock { $0.fetchLimit } }

    func fetchRecent(userID: UUID, limit: Int) async throws -> [AppNotification] {
        try state.withLock { state in
            if let failure = state.failure { throw failure }
            state.fetchLimit = limit
            return state.items
        }
    }

    func unseenCount(userID: UUID) async throws -> Int {
        await countGate?.wait()
        return try state.withLock { state in
            if let failure = state.failure { throw failure }
            return state.unseen
        }
    }

    func markAllSeen(userID: UUID, at date: Date) async throws {
        try state.withLock { state in
            if state.markFails { throw TestError() }
            state.seenAt = date
        }
    }

    func deleteSeen(userID: UUID, before date: Date) async throws {
        state.withLock { $0.deletedBefore = date }
    }

    func delete(userID: UUID, ids: [UUID]) async throws {
        try state.withLock { state in
            if state.deletesFail { throw TestError() }
            state.deletedIDs += ids
            state.items.removeAll { ids.contains($0.id) }
        }
    }

    func deleteAll(userID: UUID) async throws {
        try state.withLock { state in
            if state.deletesFail { throw TestError() }
            state.deletedIDs += state.items.map(\.id)
            state.items = []
        }
    }
}

private final class FakeBadge: AppBadge {
    private let recorded = Mutex<[Int]>([])

    var counts: [Int] {
        recorded.withLock { $0 }
    }

    func setCount(_ count: Int) async {
        recorded.withLock { $0.append(count) }
    }
}
