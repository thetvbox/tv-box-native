import Foundation

/// Why Siri, Shortcuts, or a widget couldn't do what was asked, in words the system speaks or shows.
public enum WatchNextError: Error, Equatable, CustomLocalizedStringResourceConvertible {
    case signedOut
    case nothingWaiting(showName: String)
    case noSuchEpisode(showName: String, season: Int, number: Int)
    case loadFailed(message: String)
    case saveFailed(message: String)

    public var localizedStringResource: LocalizedStringResource {
        switch self {
        case .signedOut:
            LocalizedStringResource("Open TV Box and sign in first.", bundle: IntentsText.bundle)
        case .nothingWaiting(let showName):
            LocalizedStringResource("There's no episode of \(showName) out and waiting.", bundle: IntentsText.bundle)
        case .noSuchEpisode(let showName, let season, let number):
            LocalizedStringResource("\(showName) has no season \(season), episode \(number).", bundle: IntentsText.bundle)
        case .loadFailed(let message):
            LocalizedStringResource("Couldn't read your shows: \(message)", bundle: IntentsText.bundle)
        case .saveFailed(let message):
            LocalizedStringResource("Couldn't save that: \(message)", bundle: IntentsText.bundle)
        }
    }
}
