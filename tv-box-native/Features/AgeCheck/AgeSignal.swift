import TVBoxShell

/// Where someone's age comes from: Apple's Declared Age Range on a device, a stand-in in UI tests.
protocol AgeSignal: Sendable {
    /// Whether the law where someone is has apps check their age through Apple.
    func isRequired() async throws -> Bool
    /// A UI test's answer in place of Apple's sheet, or nil on a device, where the sheet asks.
    func standInAge() async throws -> DeclaredAge?
}
