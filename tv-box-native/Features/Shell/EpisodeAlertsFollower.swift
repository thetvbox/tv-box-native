import SwiftUI
import TVBoxData
import TVBoxHome
import TVBoxNotifications

extension View {
    /// Keeps this phone's new-episode alerts in step with Home, the member's choices, and what iOS allows.
    func schedulesEpisodeAlerts(_ alerts: EpisodeAlerts, push: PushModel, home: HomeModel, userID: UUID) -> some View {
        modifier(EpisodeAlertsFollower(alerts: alerts, push: push, home: home, userID: userID))
    }
}

/// Plans again whenever something an alert depends on changes, read apart from the tabs so they don't all redraw with it.
private struct EpisodeAlertsFollower: ViewModifier {
    let alerts: EpisodeAlerts
    let push: PushModel
    let home: HomeModel
    let userID: UUID

    private var needsFirstShow: Bool {
        home.phase == .loaded && home.hasNoShows
    }

    private var plan: Plan {
        Plan(
            airings: home.airings, needsFirstShow: needsFirstShow, isAllowed: push.authorization.allowsDelivery,
            isOn: alerts.isOn, minutes: alerts.minutes
        )
    }

    func body(content: Content) -> some View {
        content
            .task(id: needsFirstShow) {
                if needsFirstShow { await push.allowQuietly() }
            }
            .task(id: plan) { await follow(plan) }
    }

    private func follow(_ plan: Plan) async {
        guard plan.isAllowed, let airings = plan.airings else { return }
        guard !plan.needsFirstShow else { return await alerts.nudgeToFirstShow(userID: userID) }
        guard let all = await home.allAirings(airings), !Task.isCancelled else { return }
        await alerts.replan(for: all)
    }

    /// Everything the alerts are worked out from.
    private struct Plan: Equatable {
        let airings: HomeAirings?
        let needsFirstShow: Bool
        let isAllowed: Bool
        // periphery:ignore - only compared
        let isOn: Bool
        // periphery:ignore - only compared
        let minutes: Int
    }
}
