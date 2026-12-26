import CryptoKit
import DeviceCheck
import Foundation
import OSLog
import Supabase
import TVBoxCore

/// Proves to the server that a sign-in comes from the real TV Box on a real Apple device, which making an account can require.
public protocol AppCheck: Sendable {
    /// Proves it once per sign-in. A failure is only logged, since the server decides what an unproven sign-in may do.
    func confirm() async
}

/// Proves nothing, for the offline app and for tests.
public struct NoAppCheck: AppCheck {
    public init() {}

    public func confirm() async {}
}

/// What Apple's App Attest offers.
protocol AppAttestor: Sendable {
    var isSupported: Bool { get }
    /// Makes a key in this device's Secure Enclave and names it.
    func generateKey() async throws -> String
    /// Apple's statement that the key belongs to this app, made over a hash the server can check.
    func attest(_ key: String, over hash: Data) async throws -> Data
}

/// Apple's own App Attest, which simulators don't have.
struct AppleAppAttestor: AppAttestor {
    var isSupported: Bool { DCAppAttestService.shared.isSupported }

    func generateKey() async throws -> String {
        try await DCAppAttestService.shared.generateKey()
    }

    func attest(_ key: String, over hash: Data) async throws -> Data {
        try await DCAppAttestService.shared.attestKey(key, clientDataHash: hash)
    }
}

/// Answers the `app-attest` function's challenge with Apple's statement.
public final class SupabaseAppCheck: AppCheck {
    private let client: SupabaseClient
    private let edgeFunctions: EdgeFunctionClient
    private let attestor: any AppAttestor
    private let defaults: UserDefaults
    private let limit: Duration
    private let logger = Logger(subsystem: AuthConstants.AppCheck.logSubsystem, category: AuthConstants.AppCheck.logCategory)

    init(client: SupabaseClient, attestor: any AppAttestor, defaults: UserDefaults, limit: Duration = AuthConstants.AppCheck.limit) {
        self.client = client
        edgeFunctions = EdgeFunctionClient(client: client)
        self.attestor = attestor
        self.defaults = defaults
        self.limit = limit
    }

    public convenience init(client: SupabaseClient) {
        self.init(client: client, attestor: AppleAppAttestor(), defaults: .standard)
    }

    public func confirm() async {
        guard attestor.isSupported, let login = try? await client.auth.session.user.id.uuidString,
              defaults.string(forKey: AuthConstants.AppCheck.confirmedLoginKey) != login else { return }
        do {
            try await Deadline.run(within: limit) { [edgeFunctions, attestor] in
                try await Self.prove(to: edgeFunctions, with: attestor)
            }
            defaults.set(login, forKey: AuthConstants.AppCheck.confirmedLoginKey)
        } catch {
            logger.error("App check failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private nonisolated static func prove(to server: EdgeFunctionClient, with attestor: any AppAttestor) async throws {
        let name = SupabaseSchema.EdgeFunction.appAttest
        let start: AppCheckAnswer = try await server.invoke(name, body: AppCheckRequest(action: .start))
        guard let challenge = start.challenge else { return }
        let key = try await attestor.generateKey()
        let statement = try await attestor.attest(key, over: Data(SHA256.hash(data: Data(challenge.utf8))))
        let finish = AppCheckRequest(action: .finish, keyID: key, statement: statement.base64EncodedString())
        let _: AppCheckAnswer = try await server.invoke(name, body: finish)
    }
}

private nonisolated struct AppCheckRequest: Encodable {
    enum Action: String, Encodable {
        case start
        case finish
    }

    let action: Action
    var keyID: String?
    var statement: String?

    enum CodingKeys: String, CodingKey {
        case action
        case keyID = "key_id"
        case statement
    }
}

/// The server's answer: a challenge to sign, or nothing left to prove.
private nonisolated struct AppCheckAnswer: Decodable {
    let challenge: String?
}
