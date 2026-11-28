import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// A profile below its header, like an account page in Music: the stats, the rating chart, and the library, each part pushing its own page.
struct ProfileBody<Header: View>: View {
    let model: ProfileModel
    let owner: ProfileOwner
    @ViewBuilder let header: Header

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Metrics.spacingLarge) {
                VStack(spacing: Metrics.spacingMedium) {
                    header
                    if let message = model.loadError {
                        ErrorText(message: message, alignment: .center)
                    }
                }
                .padding(.top, Metrics.spacingSmall)
                ProfileStatsView(model: model, owner: owner)
                if !model.ratings.isEmpty {
                    RatingChart(distribution: model.ratings, owner: owner)
                        .padding(Metrics.spacingMedium)
                        .background(Palette.card, in: .rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
                }
                ProfileLibrary(model: model, owner: owner)
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .padding(.bottom, Metrics.spacingLarge)
        }
        .background(Palette.groupedBackground)
        .refreshable { await model.refresh() }
    }
}

/// The library as one grouped card of rows like Settings: each part's symbol, name, and count, pushing its page.
private struct ProfileLibrary: View {
    let model: ProfileModel
    let owner: ProfileOwner

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("Library"))
            VStack(spacing: 0) {
                ForEach(ProfileSection.allCases, id: \.self) { section in
                    row(section)
                    if section != ProfileSection.allCases.last {
                        Divider()
                            .padding(.leading, ProfileViewConstants.libraryDividerInset)
                    }
                }
            }
            .background(Palette.card, in: .rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
        }
    }

    private func row(_ section: ProfileSection) -> some View {
        NavigationLink(value: PeopleRoute.library(owner.member, section, .recent)) {
            HStack(spacing: Metrics.spacingSmall) {
                Image(systemName: section.symbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: ProfileViewConstants.librarySymbolSize, height: ProfileViewConstants.librarySymbolSize)
                    .background(
                        section.tint.gradient,
                        in: .rect(cornerRadius: ProfileViewConstants.librarySymbolCorner, style: .continuous)
                    )
                    .accessibilityHidden(true)
                Text(section.title)
                    .font(.body)
                    .foregroundStyle(Color.primary)
                Spacer(minLength: Metrics.spacingXSmall)
                if let count = count(section) {
                    Text(count, format: .number)
                        .foregroundStyle(Palette.secondaryText)
                        .contentTransition(.numericText(value: Double(count)))
                }
                Image(systemName: ProfileViewConstants.Symbol.disclosure)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Metrics.spacingMedium)
            .frame(minHeight: ProfileViewConstants.libraryRowHeight)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.Profile.library(section.name))
    }

    /// How many entries a part holds, or nothing for the diary, which counts days rather than shows.
    private func count(_ section: ProfileSection) -> Int? {
        switch section {
        case .diary: nil
        case .history: model.history.count
        case .watchlist: model.watchlist.count
        case .dropped: model.dropped.count
        case .lists: model.lists.count
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    let owner = PreviewSamples.owner
    NavigationStack {
        ProfileBody(model: model, owner: owner) {
            Text(verbatim: "@\(owner.member.username)")
        }
    }
    .task { await model.load() }
}
