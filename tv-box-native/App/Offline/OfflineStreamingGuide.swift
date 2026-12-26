import Foundation
import TVBoxCore
import TVBoxData

/// Fixed charts and watch links for UI tests and previews: two charts of the bundled shows, and links for Severance and The Bear.
nonisolated final class OfflineStreamingGuide: StreamingGuideBackend {
    private typealias Shows = OfflineConstants.Watching
    private let faults: OfflineFaults

    init(faults: OfflineFaults) {
        self.faults = faults
    }

    func charts(region: String) async throws -> [ServiceChart] {
        try await faults.failIfAsked()
        let leaves = Calendar.current.date(byAdding: .day, value: OfflineConstants.Guide.daysUntilLeaving, to: .now) ?? .now
        return [
            ServiceChart(
                service: "netflix",
                name: "Netflix",
                top: [show(Shows.severance, "Severance"), show(Shows.shogun, "Shōgun"), show(Shows.bear, "The Bear"),
                      show(Shows.slowHorses, "Slow Horses"), show(Shows.andor, "Andor")],
                arriving: [show(Shows.andor, "Andor"), show(Shows.slowHorses, "Slow Horses")],
                leaving: [show(Shows.bear, "The Bear", leaves: leaves)]
            ),
            ServiceChart(
                service: "apple",
                name: "Apple TV",
                top: [show(Shows.severance, "Severance"), show(Shows.slowHorses, "Slow Horses"), show(Shows.nightFerry, "Night Ferry")],
                arriving: [show(Shows.coldOrbit, "Cold Orbit")]
            )
        ]
    }

    func links(showID: Int, region: String) async throws -> [WatchLink] {
        try await faults.failIfAsked()
        switch showID {
        case Shows.severance: return [link("apple", "Apple TV", OfflineConstants.Guide.severanceLink)]
        case Shows.bear: return [link("hulu", "Hulu", OfflineConstants.Guide.bearLink)]
        default: return []
        }
    }

    private func show(_ id: Int, _ title: String, leaves: Date? = nil) -> ChartShow {
        ChartShow(tmdbID: id, title: title, date: leaves.map { $0.formatted(.iso8601.year().month().day()) })
    }

    private func link(_ service: String, _ name: String, _ address: String) -> WatchLink {
        WatchLink(service: service, name: name, link: URL(string: address) ?? OfflineConstants.Guide.fallbackLink)
    }
}
