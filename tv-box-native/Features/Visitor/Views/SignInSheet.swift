import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// Asks someone looking around to sign in for what they just tapped, naming the show, over the page they stay on if they don't.
struct SignInSheet: View {
    let visit: Visit
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Metrics.spacingLarge) {
                    reason
                    VStack(spacing: Metrics.spacingMedium) {
                        SignInActions(authModel: visit.authModel, offersSavedPasskey: visit.offersSavedPasskey)
                    }
                    .frame(maxWidth: Metrics.formMaxWidth)
                }
                .padding(.horizontal, Metrics.spacingLarge)
                .padding(.bottom, Metrics.spacingLarge)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    CloseButton { visit.sheetClosed() }
                        .disabled(visit.authModel.isSigningIn)
                        .accessibilityIdentifier(AccessibilityID.Visitor.close)
                }
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.fraction(VisitorViewConstants.sheetFraction), .large])
        .interactiveDismissDisabled(visit.authModel.isSigningIn)
        .onDisappear { visit.authModel.dismissSignInError() }
        .accessibilityIdentifier(AccessibilityID.Visitor.sheet)
    }

    private var reason: some View {
        VStack(spacing: Metrics.spacingSmall) {
            picture
            VStack(spacing: Metrics.spacingXSmall) {
                title
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text("New here? This makes your account too, and it's free.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var picture: some View {
        if let show = visit.gate.request?.show, show.posterPath != nil {
            PosterImage(path: show.posterPath)
                .frame(width: VisitorViewConstants.sheetPosterWidth)
                .accessibilityHidden(true)
        } else {
            AppMark(size: VisitorViewConstants.sheetMarkSize)
        }
    }

    private var title: Text {
        if let show = visit.gate.request?.show, !show.name.isEmpty { return Text("Sign in to keep track of \(show.name)") }
        if let person = visit.person { return Text("Sign in to see @\(person)") }
        return Text("Sign in to TV Box")
    }
}

#Preview {
    let environment = PreviewSamples.environment(.browsing)
    environment.gate.ask(.start, for: ShowRef(id: OfflineConstants.Watching.severance, name: "Severance", posterPath: nil))
    return Color.clear
        .sheet(isPresented: .constant(true)) { SignInSheet(visit: environment.visit) }
}
