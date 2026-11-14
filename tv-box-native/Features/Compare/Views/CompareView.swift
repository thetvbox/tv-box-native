import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// You and another member side by side: how well your ratings match, how each of you rates, the genres you rate, and the shows you share.
struct CompareView: View {
    let member: MemberRoute
    let user: AppUser
    let data: DataServices
    @State private var model: CompareModel?

    var body: some View {
        content
            .navigationTitle("Compare")
            .navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier(AccessibilityID.Compare.screen)
            .task {
                if model == nil { model = data.members.comparison(of: user.id, with: member.id) }
                await model?.load()
            }
            .task { await data.members.directory(for: user.id).load() }
    }

    @ViewBuilder private var content: some View {
        if member.id == user.id {
            ContentUnavailableView(
                "That's You",
                systemImage: CompareViewConstants.Symbol.yourself,
                description: Text("Compare your ratings with someone else's from their profile.")
            )
        } else if let model, let comparison = model.comparison {
            compared(comparison, model: model)
        } else if let model, model.phase == .failed {
            ContentUnavailableView {
                Label("Couldn't Compare", systemImage: AppSymbols.warning)
            } description: {
                model.loadError.map { Text($0) } ?? Text("Check your connection and try again.")
            } actions: {
                Button("Try Again") { Task { await model.load() } }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier(AccessibilityID.Compare.retry)
            }
        } else {
            ProgressView()
                .controlSize(.large)
        }
    }

    private func compared(_ comparison: RatingComparison, model: CompareModel) -> some View {
        List {
            Section {
                CompareHeader(you: PersonName(user), them: theirName, username: member.username)
            }
            .listRowBackground(Color.clear)
            Section {
                CompareStats(comparison: comparison)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            Section {
                RatingsSideBySideChart(comparison: comparison, them: member.username)
            } header: {
                SectionTitle("How You Rate")
            }
            Section {
                OverlapChart(comparison: comparison, them: member.username)
            } header: {
                SectionTitle("Overlap")
            }
            GenreSection(model: model, them: member.username)
            SharedShowsSection(comparison: comparison, member: member)
        }
    }

    private var theirName: PersonName? {
        data.members.directory(for: user.id).member(member.id).map(PersonName.init)
    }
}

/// Your monogram and theirs overlapping like a shared album's people, side by side at the largest text sizes, over both names.
private struct CompareHeader: View {
    let you: PersonName
    let them: PersonName?
    let username: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Metrics.spacingSmall) {
            HStack(spacing: typeSize.isAccessibilitySize ? Metrics.spacingSmall : -CompareViewConstants.monogramOverlap) {
                Monogram(name: you, size: CompareViewConstants.monogramSize, textStyle: .title)
                Group {
                    if let them {
                        Monogram(name: them, size: CompareViewConstants.monogramSize, textStyle: .title)
                    } else {
                        Circle().fill(Palette.secondaryFill)
                    }
                }
                .frame(width: CompareViewConstants.monogramSize, height: CompareViewConstants.monogramSize)
                .overlay { Circle().stroke(Palette.companion, lineWidth: CompareViewConstants.ringWidth) }
            }
            Text("You & @\(username)")
                .font(.title3.weight(.semibold))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The two headline numbers: how well your shared ratings match, as a gauge, and how many shows you both rated.
private struct CompareStats: View {
    let comparison: RatingComparison
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Metrics.spacingSmall))
            : AnyLayout(HStackLayout(spacing: Metrics.spacingSmall))
        layout {
            tile("Taste Match", spoken: comparison.matchPercent.map { Text("\($0)%") } ?? Text("No match yet")) {
                if let match = comparison.matchPercent {
                    Gauge(value: Double(match), in: 0...Double(CompareViewConstants.percent)) {
                        Text("Taste Match")
                    } currentValueLabel: {
                        Text("\(match)%")
                            .contentTransition(.numericText(value: Double(match)))
                    }
                    .gaugeStyle(.accessoryCircularCapacity)
                    .tint(Palette.accent)
                } else {
                    Text(verbatim: "—")
                        .font(.title.weight(.bold))
                }
            }
            .accessibilityIdentifier(AccessibilityID.Compare.match)
            tile("Shows in Common", spoken: Text(comparison.shared.count, format: .number)) {
                Text(comparison.shared.count, format: .number)
                    .font(.title.weight(.bold))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// A stat as one element for VoiceOver: its title, then its value in words.
    private func tile(_ title: LocalizedStringKey, spoken: Text, @ViewBuilder value: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
            value()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Metrics.spacingSmall)
        .background(.fill.tertiary, in: .rect(cornerRadius: Metrics.controlCornerRadius, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(spoken)
    }
}

/// The shows you both rated, the biggest disagreement first, each with both ratings; or a note that you share none yet.
private struct SharedShowsSection: View {
    let comparison: RatingComparison
    let member: MemberRoute

    var body: some View {
        Section {
            if comparison.shared.isEmpty {
                ContentUnavailableView(
                    "No Overlap Yet",
                    systemImage: CompareViewConstants.Symbol.noOverlap,
                    description: Text("Once you and @\(member.username) rate the same show, it'll show up here.")
                )
            }
            ForEach(comparison.shared) { show in
                let route = ShowRoute(id: show.showID, name: show.showName, posterPath: show.showPosterPath)
                NavigationLink(value: PeopleRoute.show(route)) {
                    SharedShowRow(show: show, username: member.username)
                }
            }
        } header: {
            SectionTitle("Shows in Common")
        }
    }
}

/// A show you both rated: its poster and name, then your stars and theirs in each person's colour.
private struct SharedShowRow: View {
    let show: ComparedShow
    let username: String

    var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            PosterImage(path: show.showPosterPath, size: .w154, compact: true)
                .frame(width: CompareViewConstants.rowPosterWidth)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(show.showName)
                    .font(.body.weight(.semibold))
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Metrics.spacingSmall) { ratings }
                    VStack(alignment: .leading, spacing: Metrics.spacingTiny) { ratings }
                }
                .font(.subheadline.weight(.semibold))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private var spoken: Text {
        Text("\(show.showName), you \(show.mine, format: .number) stars, @\(username) \(show.theirs, format: .number) stars")
    }

    @ViewBuilder private var ratings: some View {
        Label { Text("You \(show.mine, format: .number)") } icon: { Image(systemName: ShowsViewConstants.Symbol.star) }
            .foregroundStyle(Palette.accent)
        Label { Text(verbatim: "@\(username) \(show.theirs.formatted())") } icon: { Image(systemName: ShowsViewConstants.Symbol.star) }
            .foregroundStyle(Palette.companion)
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.watching))
    NavigationStack {
        CompareView(member: MemberRoute(id: UUID(), username: "ada"), user: AppUser.sample(), data: environment.data)
    }
}
