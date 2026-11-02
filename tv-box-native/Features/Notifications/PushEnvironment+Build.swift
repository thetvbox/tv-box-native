import TVBoxNotifications

extension PushEnvironment {
    /// Debug builds get sandbox tokens; TestFlight and App Store builds get production ones.
    static var forThisBuild: PushEnvironment {
        #if DEBUG
        return .sandbox
        #else
        return .production
        #endif
    }
}
