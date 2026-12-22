import AppIntents
import SwiftUI
import TVBoxDesignSystem
import TVBoxIntents
import WidgetKit

/// The small widget: the top show's poster filling the tile, its next episode, and a check to mark it watched.
struct SmallUpNextView: View {
    let episode: WaitingEpisode

    var body: some View {
        VStack(alignment: .leading, spacing: WidgetConstants.tightSpacing) {
            HStack(alignment: .top) {
                if episode.isNew { NewBadge() }
                Spacer(minLength: 0)
                CheckButton(episode: episode)
            }
            Spacer(minLength: 0)
            Text(episode.showName)
                .font(.caption.weight(.semibold))
                .lineLimit(WidgetConstants.nameLines)
                .minimumScaleFactor(WidgetConstants.minimumTextScale)
            Text(episode.code)
                .font(.title2.weight(.heavy))
                .contentTransition(.numericText())
                .invalidatableContent()
            ProgressView(value: episode.progress)
                .tint(.white)
        }
        .foregroundStyle(.white)
        .fontDesign(.rounded)
        .containerBackground(for: .widget) {
            ZStack {
                PosterView(showID: episode.showID)
                LinearGradient(colors: [.clear, .black.opacity(WidgetConstants.scrimOpacity)], startPoint: .top, endPoint: .bottom)
            }
        }
    }
}

/// The medium and large widgets: a row per show, each with its poster, next episode, progress, and a check.
struct UpNextListView: View {
    let episodes: [WaitingEpisode]

    var body: some View {
        VStack(alignment: .leading, spacing: WidgetConstants.spacing) {
            Label {
                Text("Up Next")
                    .foregroundStyle(.secondary)
            } icon: {
                AppMark.image
                    .resizable()
                    .widgetAccentedRenderingMode(.desaturated)
                    .frame(width: WidgetConstants.markSize, height: WidgetConstants.markSize)
            }
            .font(.caption.weight(.semibold))
            ForEach(episodes) { episode in
                if let link = GlanceLink.url(for: episode.show) {
                    Link(destination: link) { UpNextRow(episode: episode) }
                } else {
                    UpNextRow(episode: episode)
                }
            }
            Spacer(minLength: 0)
        }
        .fontDesign(.rounded)
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

/// One show in the list: poster, name, next episode, how far through, and the check.
struct UpNextRow: View {
    let episode: WaitingEpisode

    var body: some View {
        HStack(spacing: WidgetConstants.spacing) {
            PosterView(showID: episode.showID)
                .frame(width: WidgetConstants.rowPosterWidth, height: WidgetConstants.rowPosterHeight)
                .clipShape(.rect(cornerRadius: WidgetConstants.posterCorner))
            VStack(alignment: .leading, spacing: WidgetConstants.tightSpacing) {
                HStack(spacing: WidgetConstants.badgeSpacing) {
                    Text(episode.showName)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(WidgetConstants.minimumTextScale)
                    if episode.isNew { NewBadge() }
                }
                Text(episode.title.map { "\(episode.code) · \($0)" } ?? episode.code)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(WidgetConstants.nameLines)
                    .minimumScaleFactor(WidgetConstants.minimumTextScale)
                    .invalidatableContent()
                ProgressView(value: episode.progress)
            }
            CheckButton(episode: episode)
        }
    }
}

/// The Lock Screen's rectangle: the show, its next episode, and how far through it is.
struct RectangularUpNextView: View {
    let episode: WaitingEpisode

    var body: some View {
        VStack(alignment: .leading, spacing: WidgetConstants.tightSpacing) {
            Text(episode.showName)
                .font(.headline)
                .widgetAccentable()
                .lineLimit(1)
                .minimumScaleFactor(WidgetConstants.minimumTextScale)
            Text(episode.title.map { "\(episode.code) · \($0)" } ?? episode.code)
                .font(.caption)
                .lineLimit(1)
                .minimumScaleFactor(WidgetConstants.minimumTextScale)
            ProgressView(value: episode.progress)
        }
        .containerBackground(for: .widget) {}
    }
}

/// The Lock Screen's circle: a ring of how far through the show, around the next episode's number.
struct CircularUpNextView: View {
    let episode: WaitingEpisode

    var body: some View {
        Gauge(value: episode.progress) {
            Text(episode.showName)
        } currentValueLabel: {
            Text(verbatim: "E\(episode.number)")
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .containerBackground(for: .widget) {}
    }
}

/// Nothing to show: either the member isn't signed in yet, or every show is caught up.
struct EmptyUpNextView: View {
    let isSignedIn: Bool
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .accessoryInline {
                Text(isSignedIn ? "All caught up" : "Open TV Box")
            } else {
                VStack(spacing: WidgetConstants.tightSpacing) {
                    Image(systemName: isSignedIn ? WidgetConstants.Symbol.caughtUp : WidgetConstants.Symbol.signIn)
                        .font(.title2)
                        .widgetAccentable()
                    Text(isSignedIn ? "All Caught Up" : "Open TV Box to Sign In")
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.center)
                }
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

/// Marks the episode watched in the app without opening it; before iOS 27, which can't run it in the app, it opens the show.
struct CheckButton: View {
    let episode: WaitingEpisode

    var body: some View {
        if #available(iOS 27, *) {
            Button(intent: LogNextEpisodeIntent(show: episode.show)) { check }
                .secondaryActionStyle()
                .buttonBorderShape(.circle)
                .accessibilityLabel(Text("Mark \(episode.showName) \(episode.code) Watched"))
        } else if let url = GlanceLink.url(for: episode.show) {
            Link(destination: url) { check }
                .secondaryActionStyle()
                .buttonBorderShape(.circle)
                .accessibilityLabel(Text("Open \(episode.showName) to Mark \(episode.code) Watched"))
        }
    }

    private var check: some View {
        Image(systemName: WidgetConstants.Symbol.check)
            .font(.caption.weight(.bold))
            .frame(width: WidgetConstants.checkSize, height: WidgetConstants.checkSize)
    }
}

/// A small badge for an episode out in the last week.
struct NewBadge: View {
    var body: some View {
        Text("New")
            .font(.caption2.weight(.bold))
            .textCase(.uppercase)
            .padding(.horizontal, WidgetConstants.badgeSpacing)
            .padding(.vertical, WidgetConstants.tightSpacing)
            .background(.tint, in: .capsule)
            .foregroundStyle(.white)
            .widgetAccentable()
    }
}
