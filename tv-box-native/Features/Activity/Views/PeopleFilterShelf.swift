import SwiftUI
import TVBoxActivity
import TVBoxDesignSystem

/// Everyone followed with something here, by face, to see one person's activity alone; the ring slides to whoever is picked.
struct PeopleFilterShelf: View {
    let model: ActivityModel
    @ScaledMetric(relativeTo: .caption) private var width = ActivityViewConstants.faceTileWidth
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var marks

    var body: some View {
        let news = model.peopleWithNews
        ScrollViewReader { reader in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Metrics.spacingTiny) {
                    everyone
                    ForEach(model.people) { person in
                        face(person, hasNews: news.contains(person.id))
                    }
                }
                .padding(.vertical, ActivityViewConstants.faceRingGap)
            }
            .scrollIndicators(.hidden)
            .pageScrollMargins()
            .onChange(of: model.person) { _, person in
                withAnimation(reduceMotion ? nil : .snappy) { reader.scrollTo(person, anchor: .center) }
            }
        }
        .motionSensitiveAnimation(.snappy, value: model.person)
        .sensoryFeedback(.selection, trigger: model.person)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("People"))
    }

    private var everyone: some View {
        tile(nil, name: Text("Everyone")) {
            Image(systemName: ActivityViewConstants.Symbol.everyone)
                .resizable()
                .scaledToFit()
                .foregroundStyle(Color.primary)
                .frame(width: ActivityViewConstants.everyoneSymbolSize, height: ActivityViewConstants.everyoneSymbolSize)
                .frame(width: ActivityViewConstants.faceSize, height: ActivityViewConstants.faceSize)
                .background(Palette.controlFill, in: .circle)
        }
        .accessibilityIdentifier(AccessibilityID.Choice.everyone)
    }

    /// A dot marks someone who did something new since the last visit.
    private func face(_ person: ActivityPerson, hasNews: Bool) -> some View {
        let name = PersonName(person.member)
        return tile(person.id, name: Text(name.short)) {
            ActorMonogram(id: person.id, model: model, size: ActivityViewConstants.faceSize)
                .overlay(alignment: .topTrailing) { if hasNews { newsDot } }
        }
        .accessibilityLabel(Text(name.full))
        .accessibilityValue(hasNews ? Text("New") : Text(verbatim: ""))
        .accessibilityIdentifier(AccessibilityID.Choice.person(name.full))
    }

    /// Tapping whoever is picked goes back to everyone.
    private func tile(_ id: UUID?, name: Text, @ViewBuilder picture: () -> some View) -> some View {
        let isPicked = id == model.person
        return Button { model.choose(person: isPicked ? nil : id) } label: {
            VStack(spacing: Metrics.spacingXSmall) {
                picture()
                    .opacity(isPicked || model.person == nil ? 1 : ShowsViewConstants.unchosenOpacity)
                    .overlay { if isPicked { ring } }
                name
                    .font(.caption.weight(isPicked ? .bold : .medium))
                    .foregroundStyle(isPicked ? Color.primary : Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: width)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .id(id)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    /// Stands a little out from the face, so it never covers it.
    private var ring: some View {
        Circle()
            .strokeBorder(Palette.accent, lineWidth: ActivityViewConstants.faceRingWidth)
            .matchedGeometryEffect(id: ActivityViewConstants.faceRing, in: marks)
            .padding(-ActivityViewConstants.faceRingGap)
    }

    private var newsDot: some View {
        Circle()
            .fill(Palette.accent)
            .stroke(.background, lineWidth: ActivityViewConstants.faceRingWidth)
            .frame(width: ActivityViewConstants.newsDotSize, height: ActivityViewConstants.newsDotSize)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    PeopleFilterShelf(model: model)
        .task { await model.load() }
}
