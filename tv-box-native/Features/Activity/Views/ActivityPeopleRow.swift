import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Everyone with something in view as a row of faces, the busiest first, like the people at the top of Messages:
/// tap one to see only theirs, tap them again or All to see everyone. It replaces a sheet of switches and counts.
struct ActivityPeopleRow: View {
    let model: ActivityModel

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Metrics.spacingMedium) {
                face(title: Text("All"), isOn: picked == nil, identifier: AccessibilityID.Activity.everyonePerson) {
                    Image(systemName: ActivityViewConstants.Symbol.everyone)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Palette.secondaryText)
                        .frame(width: ActivityViewConstants.faceSize, height: ActivityViewConstants.faceSize)
                        .background(Palette.quietFill, in: .circle)
                } action: {
                    model.show(only: nil)
                }
                ForEach(model.people) { person in
                    let name = PersonName(person.member)
                    face(title: Text(firstName(name)), isOn: picked == person.id, identifier: AccessibilityID.Activity.person(person.id)) {
                        Monogram(name: name, size: ActivityViewConstants.faceSize, textStyle: .headline)
                    } action: {
                        model.show(only: picked == person.id ? nil : person.id)
                    }
                    .accessibilityLabel(Text(name.full))
                }
            }
            .padding(.vertical, Metrics.spacingTiny)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
        .sensoryFeedback(.selection, trigger: picked)
        .motionSensitiveAnimation(.snappy, value: picked)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("People"))
        .accessibilityIdentifier(AccessibilityID.Activity.people)
    }

    /// The one person the feed is narrowed to, if any.
    private var picked: UUID? {
        model.selectedPeople.count == 1 ? model.selectedPeople.first : nil
    }

    /// Someone's first name under their face, or their username when that's all there is.
    private func firstName(_ name: PersonName) -> String {
        name.firstName ?? name.displayName ?? name.username
    }

    /// A round face with a ring in the app's blue while it's picked, and a short name under it.
    private func face(
        title: Text, isOn: Bool, identifier: String, @ViewBuilder image: () -> some View, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: Metrics.spacingXSmall) {
                image()
                    .padding(ActivityViewConstants.faceRingGap)
                    .overlay {
                        Circle().strokeBorder(isOn ? Palette.prominentFill : .clear, lineWidth: ActivityViewConstants.faceRing)
                    }
                title
                    .font(.caption.weight(isOn ? .semibold : .regular))
                    .foregroundStyle(isOn ? Color.primary : Palette.secondaryText)
                    .lineLimit(1)
            }
            .frame(width: ActivityViewConstants.faceTileWidth)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    ActivityPeopleRow(model: model)
        .task { await model.load() }
}
