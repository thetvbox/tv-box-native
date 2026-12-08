import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// A run of shows one person finished or rated one after another, as one line, "Grace rated 12 shows", with the first few
/// posters under it, each opening its show, so a binge never buries everyone else's news.
struct ActivityBurstRow: View {
    let burst: ActivityBurst
    let model: ActivityModel

    var body: some View {
        HStack(alignment: .top, spacing: Metrics.spacingSmall) {
            monogram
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

    @ViewBuilder private var monogram: some View {
        if let actorID = burst.actorID, let member = model.member(actorID) {
            Monogram(name: PersonName(member), size: ActivityViewConstants.rowMonogramSize, textStyle: .caption)
        } else {
            Circle().fill(Palette.quietFill)
                .frame(width: ActivityViewConstants.rowMonogramSize, height: ActivityViewConstants.rowMonogramSize)
        }
    }

    /// "Grace rated 12 shows" or "You finished 4 shows", the name in bold.
    private var sentence: Text {
        let who = Text(name).fontWeight(.semibold)
        let count = burst.events.count
        if burst.finished { return Text("\(who) finished ^[\(count) show](inflect: true)") }
        return Text("\(who) rated ^[\(count) show](inflect: true)")
    }

    private var name: String {
        guard let actorID = burst.actorID else { return String(localized: "Someone") }
        if model.isMe(actorID) { return String(localized: "You") }
        if let member = model.member(actorID) { return PersonName(member).full }
        return burst.events.first?.username.map { "@\($0)" } ?? String(localized: "Someone")
    }

    private var when: Text {
        guard let at = burst.at, burst.events.first?.atUnknown == false else { return Text("A while ago") }
        return Text(at, format: .relative(presentation: .named))
    }

    /// The line in words for VoiceOver, naming the shows it starts with.
    private var spoken: Text {
        let names = burst.events.prefix(ActivityViewConstants.burstPosters).map(\.showName).formatted(.list(type: .and))
        return Text("\(sentence), \(when), including \(names)")
    }
}
