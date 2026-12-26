import Foundation

extension URLSession {
    /// A request's body, or why the server didn't answer it with one.
    nonisolated func successfulData(for request: URLRequest) async throws -> Data {
        let (data, response) = try await data(for: request)
        guard let http = response as? HTTPURLResponse else { throw DataError.invalidResponse }
        let status = http.statusCode
        guard NetworkConstants.successStatuses.contains(status) else {
            throw status == NetworkConstants.notFoundStatus ? DataError.notFound : DataError.requestFailed(status: status)
        }
        return data
    }
}
