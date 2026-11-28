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

    /// "Top 10 on Netflix" with the service as a pop-up menu, the way Music titles a chart you can switch.
    private func header(_ chart: ServiceChart) -> some View {
        Menu {
            Picker("Service", selection: Binding(get: { chart.service }, set: { model.pickChart($0) })) {
                ForEach(model.charts) { option in
                    Text(option.name).tag(option.service)
                }
            }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingXSmall) {
                Text("Top 10 on \(chart.name)")
                    .textRole(.sectionTitle)
                    .foregroundStyle(Color.primary)
                Image(systemName: SearchViewConstants.Symbol.pickService)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Palette.accent)
            }
            .contentShape(.rect)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .padding(.horizontal, Metrics.spacingMedium)
        .accessibilityLabel(Text("Top 10 on \(chart.name)"))
        .accessibilityHint(Text("Picks another streaming service's chart."))
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier(AccessibilityID.Search.chartPicker)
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
