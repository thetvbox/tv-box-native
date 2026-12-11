import SwiftUI
import TVBoxActivity
import TVBoxData
import TVBoxDesignSystem

/// One person's run of finishes or ratings as one line with the first few posters, so a binge never buries everyone else.
struct ActivityBurstRow: View {
    let burst: ActivityBurst
    let model: ActivityModel

    var body: some View {
        HStack(alignment: .top, spacing: Metrics.spacingSmall) {
            ActorMonogram(id: burst.actorID, model: model, size: ActivityViewConstants.rowMonogramSize)
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                Text("\(sentence) \(Text("· \(when)").foregroundStyle(Palette.secondaryText))")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(spoken)
                if let average = burst.averageRating {
                    StarRow(rating: average)
                        .accessibilityLabel(Text("Average \(average, format: .number.precision(.fractionLength(0...1))) stars"))
                }
                posters
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Metrics.spacingXSmall)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Activity.row(burst.id))
        .contextMenu {
            if let actorID = burst.actorID, let member = model.member(actorID), !model.isMe(actorID) {
                PersonActions(member: member, model: model)
            }
        }
    }

    /// The first few posters, each opening its show, then how many more there are.
    private var posters: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            ForEach(burst.events.prefix(ActivityViewConstants.burstPosters)) { event in
                let route = ShowRoute(id: event.showID, name: event.showName, posterPath: event.showPosterPath)
                NavigationLink(value: PeopleRoute.show(route)) {
                    PosterImage(path: event.showPosterPath, size: .w185, compact: true)
                        .frame(width: ActivityViewConstants.burstPosterWidth)
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(Text(event.showName))
            }
            let more = burst.events.count - ActivityViewConstants.burstPosters
            if more > 0 {
                Text("+\(more)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                    .padding(.leading, Metrics.spacingTiny)
                    .accessibilityLabel(Text("and \(more) more"))
            }
        }
    }

    /// "Grace rated 12 shows" or "You finished 4 shows", the name in bold.
    private var sentence: Text {
        let who = Text(model.displayName(of: burst.actorID, fallback: burst.events.first?.username)).fontWeight(.semibold)
        let shows = Text("^[\(burst.events.count) show](inflect: true)")
        return burst.finished ? Text("\(who) finished \(shows)") : Text("\(who) rated \(shows)")
    }

    /// When the newest of them happened.
    private var when: Text {
        burst.events.first.map { ActivityFeedItem.show($0).relativeWhen } ?? Text("A while ago")
    }

    /// The line in words for VoiceOver, naming the shows it starts with.
    private var spoken: Text {
        let names = burst.events.prefix(ActivityViewConstants.burstPosters).map(\.showName).formatted(.list(type: .and))
        return Text("\(sentence), \(when), including \(names)")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    List {
        ForEach(model.days.flatMap(\.entries)) { entry in
            if case .burst(let burst) = entry {
                ActivityBurstRow(burst: burst, model: model)
            }
        }
    }
    .task { await model.load() }
}
