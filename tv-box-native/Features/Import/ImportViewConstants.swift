import SwiftUI
import UniformTypeIdentifiers

/// Sizes, symbols, timings, and file types of Import.
enum ImportViewConstants {
    /// Any file at all: the import reads by what's inside, not by its name.
    static let fileTypes: [UTType] = [.item]
    /// The most screenshots or photos picked at once.
    static let mostPhotos = 30
    static let rowPosterWidth: CGFloat = 40
    static let foundPosterWidth: CGFloat = 52
    /// The one show a picture turned out to be, large, and its seasons as smaller posters.
    static let showcasePosterWidth: CGFloat = 164
    static let showcasePosterShare = 0.29
    static let seasonPosterWidth: CGFloat = 92
    static let seasonWidestPoster: CGFloat = 180
    static let finishedPosterWidth: CGFloat = 96
    /// How small the finished posters start before they land.
    static let landingScale = 0.6
    /// The member's own picture, decoded no bigger than it's drawn.
    static let pictureSide: CGFloat = 1_200
    static let pictureSize = CGSize(width: pictureSide, height: pictureSide)
    /// How long to wait after a letter before searching.
    static let typingPause: Duration = .seconds(typingPauseSeconds)
    private static let typingPauseSeconds = 0.3
    static let tileMinimumHeight: CGFloat = 92
    static let tileColumns = 2

    /// How the Apple Intelligence glow looks and moves while reading.
    enum Glow {
        static let lineWidth: CGFloat = 3
        static let blur: CGFloat = 10
        static let turnSeconds = 4.0
        static let fullTurn = 360.0
        /// The band of light that passes over a picture being read.
        static let bandShare = 0.3
        static let bandOpacity = 0.45
        static let passSeconds = 1.6
        static let colors: [Color] = [.blue, .purple, .pink, .orange, .yellow, .cyan, .blue]
    }

    /// How a photo turns into the real poster, and the colour behind it.
    enum Showcase {
        /// How long the photo stays before it turns over.
        static let photoShows: Duration = .seconds(photoSeconds)
        private static let photoSeconds = 0.65
        static let flipSeconds = 0.9
        /// A full turn over, in degrees, and where the back comes into view.
        static let over = 180.0
        static let halfway = 90.0
        static let perspective = 0.45
        static let flipBounce = 0.22
        static let flip: Animation = .spring(duration: flipSeconds, bounce: flipBounce)
        static let shadowOpacity = 0.35
        static let shadowRadius: CGFloat = 24
        static let backdropHeight: CGFloat = 480
        static let backdropRise: CGFloat = 140
        /// How much wider than the page it is, shared by both sides.
        static let backdropSpill: CGFloat = 280
        static let backdropBlur: CGFloat = 50
        static let backdropOpacity = 0.55
    }

    /// How pictures and files are drawn and read for their text.
    nonisolated enum Reading {
        static let scanQuality: CGFloat = 0.85
        static let pagesToRead = 10
        static let pageWidth: CGFloat = 1_240
        static let pageHeight: CGFloat = 1_754
        static let pageSize = CGSize(width: pageWidth, height: pageHeight)
        static let previewScale: CGFloat = 2
        static let unnamedFile = "Import"
        /// A gap wider than this many letter heights splits a line into table cells.
        static let cellGap: CGFloat = 1.5
        /// Boxes whose middles are within this share of a letter's height are on the same line.
        static let sameLine: CGFloat = 0.5
        /// How a poster is told from other things in a photo: its shape, how much of the picture it takes, and how sure Vision is.
        static let mostPosters = 6
        static let narrowestPoster: Float = 0.5
        static let widestPoster: Float = 0.85
        static let smallestPoster: Float = 0.25
        static let posterConfidence: Float = 0.3
        static let posterPixels = 342
        /// How much of the picture a poster in its middle may fill, besides all of it.
        static let middleShares = [nearlyAll, most, justOverHalf]
        static let half: CGFloat = 0.5
        private static let nearlyAll: CGFloat = 0.85
        private static let most: CGFloat = 0.7
        private static let justOverHalf: CGFloat = 0.55
        /// The picture handed to Apple Intelligence, on its longest side, and how much of its text.
        static let lookPixels = 1_024
        static let mostWords = 1_500
    }

    enum Symbol {
        static let hero = "sparkles.tv"
        static let files = "folder"
        static let photos = "photo.on.rectangle.angled"
        static let scan = "camera.viewfinder"
        static let finished = "checkmark.circle.fill"
        static let uncertain = "questionmark.circle.fill"
        static let everyEpisode = "checkmark.circle"
        static let seasons = "square.stack"
        static let watchlist = "bookmark"
        static let find = "magnifyingglass"
        static let upToHere = "checkmark.rectangle.stack"
        static let remove = "minus.circle"
    }
}
