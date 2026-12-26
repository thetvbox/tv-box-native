/// Swift's own `Result` only catches what a synchronous closure throws.
nonisolated extension Result where Failure == any Error {
    /// What asynchronous work came to, with an error kept to be thrown later.
    public init(_ work: () async throws -> Success) async {
        do { self = .success(try await work()) } catch { self = .failure(error) }
    }
}
