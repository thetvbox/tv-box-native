import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Who's waiting for an answer, by face and name, as a row or a card that opens them all; nothing while nobody is.
struct FollowRequestsLink: View {
    let requests: [Member]
    /// On a page of its own rather than in a list, it brings its own card and chevron.
    var isCard = false

    var body: some View {
        if !requests.isEmpty {
            NavigationLink(value: PeopleRoute.followRequests) {
                if isCard {
                    HStack(spacing: Metrics.spacingSmall) {
                        label
                        DisclosureChevron()
                    }
                    .padding(Metrics.spacingMedium)
                    .cardBackground()
                    .contentShape(.rect)
                } else {
                    label
                }
            }
            .foregroundStyle(Color.primary)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityID.Members.requests)
        }
    }

    private var label: some View {
        HStack(spacing: Metrics.spacingSmall) {
            FacePile(names: requests.map(PersonName.init), size: PeopleViewConstants.pileFaceSize)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text("Follow Requests")
                    .textRole(.rowTitle)
                who
                    .textRole(.rowDetail)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var who: Text {
        let first = requests.first.map { PersonName($0).full } ?? ""
        let others = requests.count - 1
        return others > 0 ? Text("\(first) and \(others) more") : Text("\(first) wants to follow you")
    }
}

/// Accept and Decline, side by side or stacked where they don't fit, with a tap of success once someone is let in.
struct RequestButtons: View {
    let member: Member
    let directory: MembersModel
    @State private var accepted = false

    var body: some View {
        FittingRow(spacing: Metrics.spacingXSmall) {
            Button { answer(accept: true) } label: { label("Accept", Palette.prominentFillLabel) }
                .tint(Palette.prominentFill)
                .accessibilityLabel(Text("Accept @\(member.username)"))
                .accessibilityIdentifier(AccessibilityID.Members.accept(member.username))
            Button { answer(accept: false) } label: { label("Decline", Palette.secondaryFillLabel) }
                .tint(Palette.secondaryFill)
                .accessibilityLabel(Text("Decline @\(member.username)"))
                .accessibilityIdentifier(AccessibilityID.Members.decline(member.username))
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .sensoryFeedback(.success, trigger: accepted) { _, now in now }
    }

    private func label(_ title: LocalizedStringKey, _ color: Color) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
    }

    private func answer(accept: Bool) {
        Task { accepted = await directory.answerRequest(from: member, accept: accept) && accept }
    }
}

/// Everyone asking to follow you, each with Accept and Decline; someone let in stays on the page to follow back.
struct FollowRequestsView: View {
    let directory: MembersModel
    /// Everyone who has been on the page, so someone let in keeps their place.
    @State private var shown: [Member] = []
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        content
            .navigationTitle("Follow Requests")
            .readableContentWidth()
            // The system cuts a large title short rather than wrap it at the largest text sizes.
            .navigationBarTitleDisplayMode(typeSize.isAccessibilitySize ? .inline : .large)
            .accessibilityIdentifier(AccessibilityID.Members.requestsScreen)
            .task {
                await directory.load()
                await directory.refreshFollows()
            }
            .onChange(of: directory.requests, initial: true) { _, requests in
                shown += requests.filter { !shown.contains($0) }
            }
    }

    private var content: some View {
        let failure = LoadFailureView(
            title: "Couldn't Load Requests", message: directory.loadError, retryID: AccessibilityID.Members.retry
        ) {
            await directory.load()
        }
        return PhasedContent(phase: directory.phase, failure: failure) {
            if people.isEmpty {
                EmptyState(
                    "No Follow Requests",
                    systemImage: PeopleViewConstants.Symbol.noRequests,
                    description: Text("When someone asks to follow you, they show up here.")
                )
            } else {
                list
            }
        }
        .motionSensitiveAnimation(.snappy, value: people.map(\.id))
    }

    private var list: some View {
        List {
            Section {
                ForEach(people) { member in
                    row(member)
                }
            } footer: {
                Text("People you accept can see what you watch. Nobody is told when you decline.")
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .pullToRefresh { await directory.refreshFollows() }
    }

    /// Those still waiting and those let in; someone turned down is gone.
    private var people: [Member] {
        shown.filter { isWaiting($0) || directory.followsYou($0) }
    }

    private func isWaiting(_ member: Member) -> Bool {
        directory.requests.contains { $0.id == member.id }
    }

    @ViewBuilder private func row(_ member: Member) -> some View {
        if isWaiting(member) {
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                NavigationLink(value: PeopleRoute.member(MemberRoute(member))) {
                    PersonLabel(member: member)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .hidesNavigationLinkIndicator()
                RequestButtons(member: member, directory: directory)
            }
            .padding(.vertical, Metrics.spacingTiny)
        } else {
            MemberRow(member: member, model: directory)
        }
    }
}

#Preview("Requests") {
    NavigationStack { FollowRequestsView(directory: PreviewSamples.directory) }
}

#Preview("Link") {
    @Previewable @State var model = PreviewSamples.directory
    NavigationStack {
        FollowRequestsLink(requests: model.members, isCard: true)
            .padding()
    }
    .task { await model.load() }
}
