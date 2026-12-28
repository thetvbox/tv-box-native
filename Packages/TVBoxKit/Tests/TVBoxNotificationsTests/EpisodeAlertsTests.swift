import Foundation
import Synchronization
import Testing
import TVBoxData
@testable import TVBoxNotifications
import TVBoxTestSupport
import UserNotifications

@MainActor
struct EpisodeAlertsTests {
    private static let severance = ShowRef(id: 1, name: "Severance", posterPath: "/sev.jpg")
    private static let andor = ShowRef(id: 2, name: "Andor", posterPath: nil)

    private let suite = TestDefaults()
    private let clock = TestClock(DataFixtures.date("2026-06-15T12:00:00Z"))
    private let center = RecordingAlertCenter()

    private func makeAlerts() -> EpisodeAlerts {
        let clock = clock
        return EpisodeAlerts(center: center, defaults: suite.values, now: { clock.now }, calendar: .utc)
    }

    private func episode(_ number: Int, of show: ShowRef = severance, season: Int = 2, on day: String) -> AiringEpisode {
        AiringEpisode(show: show, season: season, number: number, day: DataFixtures.date("\(day)T00:00:00Z"))
    }

    @Test func anEpisodeIsToldOnItsDayAtSixWithItsShow() async throws {
        await makeAlerts().replan(for: [episode(5, on: "2026-06-22")])

        let alert = try #require(center.alerts.first)
        #expect(center.alerts.count == 1)
        #expect(alert.title == "Severance")
        #expect(alert.body == "Season 2, Episode 5 comes out today.")
        #expect(alert.show == Self.severance)
        #expect(alert.fires == DateComponents(year: 2026, month: 6, day: 22, hour: 18, minute: 0))
        #expect(center.withPosters == [alert.id])
    }

    @Test func aSeasonStartingAndSeveralEpisodesOfOneShowAreSaidInOneAlertEach() async {
        await makeAlerts().replan(for: [
            episode(2, season: 3, on: "2026-06-20"), episode(1, season: 3, on: "2026-06-20"),
            episode(3, season: 3, on: "2026-06-27"), episode(4, season: 3, on: "2026-06-27")
        ])

        #expect(center.alerts.map(\.title) == ["Severance", "Severance"])
        #expect(center.alerts.map(\.body) == ["Season 3 starts today.", "2 new episodes come out today."])
    }

    @Test func severalShowsOnADayShareOneAlertThatNamesThreeAtMost() async {
        let others = [(3, "The Bear"), (4, "Slow Horses"), (5, "Shōgun")].map { ShowRef(id: $0.0, name: $0.1, posterPath: nil) }

        await makeAlerts().replan(for: [
            episode(5, on: "2026-06-22"), episode(1, of: Self.andor, on: "2026-06-22"), episode(6, on: "2026-06-29"),
            episode(2, of: Self.andor, on: "2026-06-29")
        ] + others.map { episode(1, of: $0, on: "2026-06-29") })

        #expect(center.alerts.map(\.title) == ["New Episodes Today", "New Episodes Today"])
        #expect(center.alerts.map(\.body) == ["Severance and Andor", "Severance, Andor, The Bear, and 2 more"])
        #expect(center.alerts.allSatisfy { $0.show == nil })
        #expect(center.withPosters.isEmpty)
    }

    @Test func aDayWhoseTimeHasPassedOrThatsTooFarOffGetsNone() async {
        let alerts = makeAlerts()
        await alerts.replan(for: [episode(1, on: "2026-06-15"), episode(2, on: "2026-09-15")])
        #expect(center.alerts.map(\.fires.day) == [15])

        clock.advance(by: 7 * 3_600)
        await alerts.replan(for: [episode(1, on: "2026-06-15"), episode(2, on: "2026-09-15")])
        #expect(center.alerts.isEmpty)
    }

    @Test func onlyWhatChangedIsSetAgain() async {
        let alerts = makeAlerts()
        await alerts.replan(for: [episode(5, on: "2026-06-22"), episode(6, on: "2026-06-29")])
        #expect(center.scheduled == 2)

        await alerts.replan(for: [episode(5, on: "2026-06-22"), episode(6, on: "2026-06-29")])
        #expect(center.scheduled == 2)

        await alerts.replan(for: [episode(5, on: "2026-06-22"), episode(6, on: "2026-06-30")])
        #expect(center.scheduled == 3)
        #expect(center.alerts.map(\.fires.day) == [22, 30])
    }

    @Test func aPosterThatDidntArriveIsTriedAgainNextTime() async {
        center.hasPosters = false
        let alerts = makeAlerts()
        await alerts.replan(for: [episode(5, on: "2026-06-22")])
        #expect(center.withPosters.isEmpty)

        center.hasPosters = true
        await alerts.replan(for: [episode(5, on: "2026-06-22")])

        #expect(center.withPosters.count == 1)
        #expect(center.scheduled == 1)
    }

    @Test func theMembersTimeAndChoiceAreKept() async throws {
        let alerts = makeAlerts()
        #expect(alerts.isOn)
        #expect(alerts.time == DataFixtures.date("2026-06-15T18:00:00Z"))

        alerts.setTime(DataFixtures.date("2026-06-15T08:30:00Z"))
        await alerts.replan(for: [episode(5, on: "2026-06-22")])
        #expect(center.alerts.first?.fires.hour == 8)
        #expect(center.alerts.first?.fires.minute == 30)
        #expect(makeAlerts().time == DataFixtures.date("2026-06-15T08:30:00Z"))

        alerts.setOn(false)
        await alerts.replan(for: [episode(5, on: "2026-06-22")])
        #expect(center.alerts.isEmpty)
        #expect(!makeAlerts().isOn)
    }

    @Test func onAPhoneTheTimeIsTodays() {
        let alerts = EpisodeAlerts(center: OfflineAlertCenter(), defaults: suite.values)
        #expect(Calendar.autoupdatingCurrent.component(.hour, from: alerts.time) == 18)
        #expect(Calendar.autoupdatingCurrent.isDateInToday(alerts.time))
    }

    @Test func aMemberWithNoShowIsNudgedOnceTwoDaysOnAndNeverAgain() async {
        let alerts = makeAlerts()
        await alerts.nudgeToFirstShow(userID: DataFixtures.userID)
        #expect(center.alerts.map(\.title) == ["What Are You Watching?"])
        #expect(center.alerts.first?.fires == DateComponents(year: 2026, month: 6, day: 17, hour: 18, minute: 0))

        clock.advance(by: 86_400)
        await alerts.nudgeToFirstShow(userID: DataFixtures.userID)
        #expect(center.alerts.first?.fires.day == 17)

        clock.advance(by: 2 * 86_400)
        await alerts.nudgeToFirstShow(userID: DataFixtures.userID)
        #expect(center.alerts.isEmpty)
    }

    @Test func addingAShowOrTurningAlertsOffTakesTheNudgeBack() async {
        let alerts = makeAlerts()
        await alerts.nudgeToFirstShow(userID: DataFixtures.userID)
        await alerts.replan(for: [])
        #expect(center.alerts.isEmpty)

        await alerts.nudgeToFirstShow(userID: DataFixtures.userID)
        alerts.setOn(false)
        await alerts.nudgeToFirstShow(userID: DataFixtures.userID)
        #expect(center.alerts.isEmpty)
    }

    @Test func signingOutTakesEverythingBack() async {
        let alerts = makeAlerts()
        await alerts.replan(for: [episode(5, on: "2026-06-22")])
        await alerts.signedOut()
        #expect(center.alerts.isEmpty)
    }

    @Test func iosIsHandedTheTextTimeAndShow() async throws {
        await makeAlerts().replan(for: [episode(5, on: "2026-06-22")])
        let alert = try #require(center.alerts.first)

        let request = alert.request

        #expect(request.identifier == alert.id)
        #expect(EpisodeAlert.isAlert(request.identifier))
        #expect(request.content.title == "Severance")
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.dateComponents.hour == 18)
        #expect(!trigger.repeats)
        let payload = NotificationPayload(userInfo: request.content.userInfo)
        #expect(payload.opensHome)
        #expect(payload.show == Self.severance)
        #expect(EpisodeAlert.fingerprint(of: request) == alert.fingerprint)
        let other = UNNotificationRequest(identifier: "someone-else", content: request.content, trigger: nil)
        #expect(EpisodeAlert.fingerprint(of: other) == nil)
        let bare = UNNotificationRequest(identifier: alert.id, content: UNNotificationContent(), trigger: nil)
        #expect(EpisodeAlert.fingerprint(of: bare)?.isEmpty == true)
    }

    @Test func iosWouldDeliverItThatEveningOnThePhonesOwnClock() async throws {
        let calendar = Calendar.autoupdatingCurrent
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now)))
        await EpisodeAlerts(center: center, defaults: suite.values)
            .replan(for: [AiringEpisode(show: Self.severance, season: 2, number: 5, day: tomorrow)])

        let trigger = try #require(center.alerts.first?.request.trigger as? UNCalendarNotificationTrigger)

        #expect(trigger.nextTriggerDate() == calendar.date(bySettingHour: 18, minute: 0, second: 0, of: tomorrow))
    }

    @Test func aPosterChangesOnlyWhatTellsItApart() async throws {
        await makeAlerts().replan(for: [episode(5, on: "2026-06-22")])
        let alert = try #require(center.alerts.first)
        let picture = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).png")
        try #require(Data(base64Encoded: Self.pixel)).write(to: picture)

        let request = alert.request(with: try UNNotificationAttachment(identifier: "poster", url: picture))

        #expect(request.content.attachments.count == 1)
        #expect(request.content.body == alert.body)
        #expect(EpisodeAlert.fingerprint(of: request) == alert.posterFingerprint)
    }

    @Test func theOfflineCenterKeepsAndDropsAlerts() async {
        let offline = OfflineAlertCenter()
        let clock = clock
        let alerts = EpisodeAlerts(center: offline, defaults: suite.values, now: { clock.now }, calendar: .utc)
        await alerts.replan(for: [episode(5, on: "2026-06-22"), episode(6, on: "2026-06-29")])
        #expect(await offline.waiting().count == 2)

        await alerts.replan(for: [episode(6, on: "2026-06-29")])
        #expect(await offline.waiting().count == 1)

        await alerts.signedOut()
        #expect(await offline.waiting().isEmpty)
    }

    private static let pixel =
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="
}

/// Keeps what iOS would, soonest first, and counts what it was asked to set.
private final class RecordingAlertCenter: AlertCenter {
    private struct State {
        var alerts: [String: EpisodeAlert] = [:]
        var posters: Set<String> = []
        var scheduled = 0
        var hasPosters = true
    }

    private let state = Mutex(State())

    var alerts: [EpisodeAlert] {
        state.withLock { state in
            state.alerts.values.sorted { ($0.fires.month ?? 0, $0.fires.day ?? 0) < ($1.fires.month ?? 0, $1.fires.day ?? 0) }
        }
    }

    var withPosters: Set<String> { state.withLock { $0.posters } }
    var scheduled: Int { state.withLock { $0.scheduled } }

    var hasPosters: Bool {
        get { state.withLock { $0.hasPosters } }
        set { state.withLock { $0.hasPosters = newValue } }
    }

    func waiting() async -> [String: String] {
        state.withLock { state in
            let posters = state.posters
            return state.alerts.mapValues { posters.contains($0.id) ? $0.posterFingerprint : $0.fingerprint }
        }
    }

    func schedule(_ alert: EpisodeAlert) async {
        state.withLock { state in
            state.alerts[alert.id] = alert
            state.posters.remove(alert.id)
            state.scheduled += 1
        }
    }

    func addPoster(to alert: EpisodeAlert) async {
        state.withLock { state in
            if state.hasPosters { state.posters.insert(alert.id) }
        }
    }

    func remove(_ ids: [String]) async {
        state.withLock { state in
            for id in ids { state.alerts[id] = nil }
            state.posters.subtract(ids)
        }
    }

    func removeAll() async {
        state.withLock { state in
            state.alerts = [:]
            state.posters = []
        }
    }
}
