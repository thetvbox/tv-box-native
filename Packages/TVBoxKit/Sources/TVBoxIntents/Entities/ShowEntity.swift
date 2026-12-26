import AppIntents
import CoreSpotlight
import CoreTransferable
import Foundation
import TVBoxData

/// A show the member tracks, as Siri, Shortcuts, Spotlight, and Apple Intelligence know it.
public struct ShowEntity: AppEntity, IndexedEntity, Hashable, Sendable {
    public static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Show", numericFormat: "\(placeholder: .int) shows")
    public static let defaultQuery = ShowEntityQuery()

    public let id: Int
    public let name: String
    public let posterPath: String?

    public init(id: Int, name: String, posterPath: String?) {
        self.id = id
        self.name = name
        self.posterPath = posterPath
    }

    public init(_ show: ShowRef) {
        self.init(id: show.id, name: show.name, posterPath: show.posterPath)
    }

    public var ref: ShowRef { ShowRef(id: id, name: name, posterPath: posterPath) }

    public var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            image: TmdbImage.poster(posterPath, size: .w185).map { DisplayRepresentation.Image(url: $0) }
        )
    }

    /// Spotlight finds the show by its name.
    public var attributeSet: CSSearchableItemAttributeSet {
        let attributes = defaultAttributeSet
        attributes.displayName = name
        attributes.thumbnailURL = TmdbImage.poster(posterPath, size: .w185)
        return attributes
    }
}

extension ShowEntity: Transferable {
    /// Shared or dragged, a show is a link to its page in the web app.
    public static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { show in
            guard let link = WebLink.show(show.id) else { throw URLError(.badURL) }
            return link
        }
    }
}
