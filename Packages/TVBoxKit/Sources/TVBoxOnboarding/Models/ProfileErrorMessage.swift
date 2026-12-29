import Foundation
import TVBoxCore

/// Why a profile answer didn't save: our own messages as they are, and a dropped connection or a database error in plain words.
public nonisolated enum ProfileErrorMessage {
    public static func message(for error: any Error) -> String {
        if let error = error as? BackendError, let message = error.errorDescription { return message }
        if let message = OfflineMessage.text(for: error) { return message }
        if SupabaseSchema.isObjectionable(error) { return String(localized: "That name isn't allowed. Try another.", bundle: .module) }
        return String(localized: "Couldn't save your profile. Try again.", bundle: .module)
    }
}
