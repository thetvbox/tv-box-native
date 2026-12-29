import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// One show at a time over its own colours, with large stars; nothing is rated until Rate is pressed, and then the next one slides in.
struct RatingSheet: View {
    @State private var round: RatingRound
    @Environment(\.dismiss) private var dismiss

    init(round: RatingRound) {
        _round = State(initialValue: round)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let entry = round.current {
                    page(entry)
                        .id(entry.id)
                        .transition(.push(from: .trailing))
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .motionSensitiveAnimation(.snappy, value: round.position)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .adaptiveBottomBar { action }
        }
        .errorAlert(message: round.errorMessage, dismiss: round.dismissError)
        .sensoryFeedback(.success, trigger: round.savedCount)
        .onChange(of: round.isOver) { _, isOver in if isOver { dismiss() } }
        .accessibilityIdentifier(AccessibilityID.Profile.ratingSheet)
    }

    private func page(_ entry: RatingRound.Entry) -> some View {
        VStack(spacing: Metrics.spacingLarge) {
            PosterImage(path: entry.show.posterPath, size: .w500)
                .showcasePosterSize(isLarge: true)
                .showcaseShadow()
                .padding(.top, Metrics.spacingSmall)
            VStack(spacing: Metrics.spacingXSmall) {
                Text(verbatim: entry.show.name)
                    .font(.largeTitle.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                if let finishedAt = entry.finishedAt {
                    Text("Finished \(finishedAt, format: .dateTime.month(.abbreviated).day().year())")
                        .textRole(.rowDetail)
                }
            }
            stars(entry)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .pageMargins()
        .padding(.bottom, Metrics.spacingLarge)
        .frame(maxWidth: Metrics.readableWidth)
        .frame(maxWidth: .infinity)
        .background(alignment: .top) { PosterBackdrop(posterPath: entry.show.posterPath) }
    }

    private func stars(_ entry: RatingRound.Entry) -> some View {
        VStack(spacing: Metrics.spacingXSmall) {
            StarRatingControl(
                label: Text("Rate \(entry.show.name)"), rating: round.picked, estimate: entry.estimate, font: .largeTitle
            ) { round.picked = $0 }
                .imageScale(.large)
                // Five stars at the very largest sizes would be wider than the page.
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .disabled(round.isSaving)
                .accessibilityIdentifier(AccessibilityID.Profile.ratingStars)
            hint
                .textRole(.rowDetail)
                .contentTransition(.numericText())
                .motionSensitiveAnimation(.snappy, value: round.picked)
                .accessibilityHidden(true)
        }
    }

    /// What the stars say in words, so half a star is never in doubt before it's saved.
    private var hint: Text {
        round.picked.map(Text.stars) ?? Text("Tap or slide to choose")
    }

    private var title: Text {
        round.entries.count > 1 ? Text("\(round.position + 1) of \(round.entries.count)") : Text("Your Rating")
    }

    private var action: some View {
        GlassActionButton(title: actionTitle, style: .prominent, isBusy: round.isSaving) { Task { await round.save() } }
            .disabled(!round.canSave)
            .accessibilityIdentifier(AccessibilityID.Profile.ratingSave)
            .padding(.horizontal, Metrics.spacingLarge)
            .padding(.vertical, Metrics.spacingSmall)
            .frame(maxWidth: Metrics.formMaxWidth)
    }

    private var actionTitle: LocalizedStringKey {
        if round.isRemoving { return "Remove Rating" }
        return round.current?.rating == nil ? "Rate" : "Save Rating"
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            CloseButton { dismiss() }
        }
        if round.entries.count > 1 {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Skip") { round.skip() }
                    .disabled(round.isSaving)
                    .accessibilityIdentifier(AccessibilityID.Profile.ratingSkip)
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.profile
    Group {
        if let show = model.unrated.first { RatingSheet(round: model.ratingRound(from: show)) }
    }
    .task { await model.load() }
}
