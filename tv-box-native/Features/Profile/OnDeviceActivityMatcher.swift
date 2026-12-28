import FoundationModels
import TVBoxProfile

/// Chooses with Apple Intelligence's on-device model, one show at a time, so what someone watches never leaves the phone.
@available(iOS 26, *)
struct OnDeviceActivityMatcher: ActivityMatcher {
    /// The model where it's ready; nil on iOS 18 or devices without it, where the comparisons are only shuffled.
    static var ifReady: (any ActivityMatcher)? {
        SystemLanguageModel.default.isAvailable ? OnDeviceActivityMatcher() : nil
    }

    func activity(suiting show: String, overview: String) async -> String? {
        let session = LanguageModelSession(instructions: Instructions("""
            You match a TV show with the activity that belongs most to its world. \
            Activities: \(WatchTimeLines.names.joined(separator: "; ")).
            """))
        let options = GenerationOptions(samplingMode: .greedy)
        return try? await session.respond(to: "\(show): \(overview)", generating: MatchedActivity.self, options: options).content.activity
    }
}

/// The show's world first, since the model chooses better once it has said what that is.
@available(iOS 26, *)
@Generable
private struct MatchedActivity {
    @Guide(description: "What the people in the show do, or where it is set, in a few words")
    var world: String
    @Guide(description: "The activity from the list closest to that", .anyOf(WatchTimeLines.names))
    var activity: String
}
