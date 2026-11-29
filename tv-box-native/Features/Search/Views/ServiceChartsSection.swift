import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Each service's own charts, like Top Charts in the App Store: its Top 10 as it ranks them, what arrived, and what is leaving.
struct ServiceChartsSection: View {
    let model: SearchModel
    let zoom: Namespace.ID
    let library: UserLibrary
    let userID: UUID

    var body: some View {
        if let chart {
            VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
                VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                    header(chart)
                    let top = model.shows(in: chart.top)
                    if top.isEmpty {
                        LoadingIndicator()
                            .frame(maxWidth: .infinity, minHeight: SearchViewConstants.chartPlaceholderHeight)
                    } else {
                        shelf(top, section: SearchViewConstants.chartSection(chart.service, SearchViewConstants.topList), ranked: true)
                            .accessibilityIdentifier(AccessibilityID.Search.topChart)
                    }
                    Text("Ranked by \(chart.name). Charts from Movie of the Night.")
                        .textRole(.meta)
                        .foregroundStyle(Palette.secondaryText)
                        .padding(.horizontal, Metrics.spacingMedium)
                }
                let arriving = model.shows(in: chart.arriving)
                if !arriving.isEmpty {
                    titled(Text("New on \(chart.name)")) {
                        shelf(arriving, section: SearchViewConstants.chartSection(chart.service, SearchViewConstants.arrivingList))
                    }
                }
                let leaving = model.shows(in: chart.leaving)
                if !leaving.isEmpty {
                    titled(Text("Leaving \(chart.name) Soon")) {
                        shelf(
                            leaving,
                            section: SearchViewConstants.chartSection(chart.service, SearchViewConstants.leavingList),
                            captions: departures(chart)
                        )
                    }
                    .accessibilityIdentifier(AccessibilityID.Search.leaving)
                }
            }
            .task(id: chart.service) { await model.loadChartShows(for: chart.service) }
            .motionSensitiveAnimation(.snappy, value: chart.service)
            .sensoryFeedback(.selection, trigger: chart.service)
        }
    }

    private var chart: ServiceChart? {
        model.pickedChart
    }

    /// "Top 10 on Netflix" over a chip per service, the picked one filled, like the category chips in the App Store.
    private func header(_ chart: ServiceChart) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            SectionHeader(Text("Top 10 on \(chart.name)"))
                .padding(.horizontal, Metrics.spacingMedium)
                .contentTransition(.opacity)
            ScrollView(.horizontal) {
                HStack(spacing: Metrics.spacingXSmall) {
                    ForEach(model.charts) { option in
                        let picked = option.service == chart.service
                        Button(option.name) { model.pickChart(option.service) }
                            .buttonStyle(ChipButtonStyle(isSelected: picked))
                            .accessibilityIdentifier(AccessibilityID.Search.serviceChip(option.service))
                    }
                }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Streaming services"))
            .accessibilityIdentifier(AccessibilityID.Search.chartPicker)
        }
    }

    private func titled(_ title: Text, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(title)
                .padding(.horizontal, Metrics.spacingMedium)
            content()
        }
        .accessibilityElement(children: .contain)
    }

    private func shelf(
        _ shows: [TmdbShowSummary], section: String, ranked: Bool = false, captions: [Int: Text] = [:]
    ) -> some View {
        SearchPosterShelf(
            title: nil, section: section, shows: shows, ranked: ranked, captions: captions,
            model: model, zoom: zoom, library: library, userID: userID
        )
    }

    /// "Leaves Dec 5" under each leaving show whose day is known.
    private func departures(_ chart: ServiceChart) -> [Int: Text] {
        chart.leaving.reduce(into: [:]) { captions, show in
            if let day = show.day {
                captions[show.tmdbID] = Text("Leaves \(day, format: .dateTime.month(.abbreviated).day())")
            }
        }
    }
}

#Preview {
    @Previewable @State var model = SearchModel(
        services: PreviewSamples.search,
        recents: RecentSearches(userID: PreviewSamples.user.id)
    )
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
