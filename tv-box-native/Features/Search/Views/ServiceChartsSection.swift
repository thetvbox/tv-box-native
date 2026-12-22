import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Each service's charts, like Top Charts in the App Store: Top 10, arrivals, and departures, holding its place from the start.
struct ServiceChartsSection: View {
    let model: SearchModel
    let zoom: Namespace.ID
    let library: UserLibrary
    let userID: UUID

    var body: some View {
        if model.chartsPhase != .failed, !(model.chartsPhase == .loaded && model.charts.isEmpty) {
            let chart = model.pickedChart
            VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
                VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                    SectionHeader(Text("Top 10"))
                        .padding(.horizontal, Metrics.spacingMedium)
                    picker(chart)
                    top(chart)
                }
                if let chart {
                    list(chart.arriving, of: chart, title: Text("New on \(chart.name)"), name: SearchViewConstants.arrivingList)
                    list(
                        chart.leaving, of: chart, title: Text("Leaving \(chart.name) Soon"), name: SearchViewConstants.leavingList,
                        captions: departures(chart.leaving)
                    )
                    .accessibilityIdentifier(AccessibilityID.Search.leaving)
                }
            }
            .task(id: chart?.service) {
                guard let service = chart?.service else { return }
                await model.loadChartShows(for: service)
                await model.prefetchChartTops()
            }
            .sensoryFeedback(.selection, trigger: chart?.service)
            // A service with fewer lists closes the gap smoothly instead of snapping.
            .motionSensitiveAnimation(Motion.entrance, value: chart?.service)
        }
    }

    /// A chip per service, the picked one filled, like the category chips in the App Store; stand-ins hold the row until they load.
    private func picker(_ chart: ServiceChart?) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: Metrics.spacingXSmall) {
                if let chart {
                    ForEach(model.charts) { option in
                        Button { model.pickChart(option.service) } label: { chipLabel(option) }
                            .buttonStyle(.chip(isSelected: option.service == chart.service))
                            .accessibilityIdentifier(AccessibilityID.Search.serviceChip(option.service))
                    }
                } else {
                    ForEach(0..<SearchViewConstants.placeholderServices, id: \.self) { _ in
                        Button(SearchViewConstants.placeholderServiceName) {}
                            .buttonStyle(.chip)
                            .redacted(reason: .placeholder)
                            .disabled(true)
                    }
                    .placeholderBreathing()
                    .accessibilityHidden(true)
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Streaming services"))
        .accessibilityIdentifier(AccessibilityID.Search.chartPicker)
    }

    /// The service's logo, once known, before its name.
    private func chipLabel(_ chart: ServiceChart) -> some View {
        HStack(spacing: Metrics.spacingBullet) {
            if let logo = model.logo(of: chart.name) {
                ProviderLogo(path: logo, size: SearchViewConstants.chartLogoSize, cornerRadius: SearchViewConstants.chartLogoCorner)
            }
            Text(chart.name)
        }
    }

    @ViewBuilder private func top(_ chart: ServiceChart?) -> some View {
        let shows = chart.map { model.isLoading($0.top) ? [] : model.shows(in: $0.top) } ?? []
        if chart == nil || !shows.isEmpty || model.isLoading(chart?.top ?? []) {
            shelf(
                shows,
                expected: chart?.top.count ?? SearchViewConstants.shelfLimit,
                section: section(chart, SearchViewConstants.topList),
                ranked: true
            )
            .accessibilityIdentifier(AccessibilityID.Search.topChart)
        }
    }

    /// One of the service's other lists under its own heading, holding its places while it loads and gone when it has nothing.
    @ViewBuilder private func list(
        _ list: [ChartShow], of chart: ServiceChart, title: Text, name: String, captions: [Int: Text] = [:]
    ) -> some View {
        let loading = model.isLoading(list)
        let shows = loading ? [] : model.shows(in: list)
        if loading || !shows.isEmpty {
            shelf(shows, expected: list.count, section: section(chart, name), title: title, captions: captions)
        }
    }

    private func section(_ chart: ServiceChart?, _ list: String) -> String {
        SearchViewConstants.chartSection(chart?.service ?? SearchViewConstants.placeholderSection, list)
    }

    private func shelf(
        _ shows: [TmdbShowSummary], expected: Int, section: String, title: Text? = nil, ranked: Bool = false, captions: [Int: Text] = [:]
    ) -> SearchPosterShelf {
        SearchPosterShelf(
            title: title, section: section, shows: shows, expected: expected, ranked: ranked, captions: captions,
            model: model, zoom: zoom, library: library, userID: userID
        )
    }

    /// "Leaves Dec 5" under each leaving show whose day is known.
    private func departures(_ list: [ChartShow]) -> [Int: Text] {
        list.reduce(into: [:]) { captions, show in
            if let day = show.day {
                captions[show.tmdbID] = Text("Leaves \(day, format: .dateTime.month(.abbreviated).day())")
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    @Previewable @Namespace var zoom
    let environment = PreviewSamples.environment()
    NavigationStack {
        ScrollView {
            ServiceChartsSection(
                model: model,
                zoom: zoom,
                library: environment.data.members.library(for: PreviewSamples.user.id),
                userID: PreviewSamples.user.id
            )
        }
    }
    .task { await model.loadCharts() }
}
