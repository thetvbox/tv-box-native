import Foundation
import Testing
import TVBoxCore
import TVBoxTestSupport

struct EdgeFunctionClientTests {
    private struct Echo: Decodable, Sendable {
        let value: String
    }

    private struct Payload: Encodable {
        let name: String
    }

    private func invoke(answering response: StubResponse) async throws -> (Echo, StubServer) {
        let server = StubServer { _ in response }
        let echo: Echo = try await EdgeFunctionClient(client: server.makeClient()).invoke("echo", body: Payload(name: "ada"))
        return (echo, server)
    }

    @Test func decodesASuccessfulResponse() async throws {
        let (echo, server) = try await invoke(answering: .json(#"{"value":"ok"}"#))
        #expect(echo.value == "ok")
        #expect(server.requests.first?.path == "/functions/v1/echo")
        #expect(server.requests.first?.body.contains(#""name":"ada""#) == true)
    }

    @Test func surfacesTheServersErrorMessage() async {
        await #expect(throws: BackendError.server("nope")) {
            try await invoke(answering: .json(#"{"error":"nope"}"#, status: 400))
        }
    }

    @Test func fallsBackToAGenericMessageWhenTheErrorBodyIsUnreadable() async {
        do {
            _ = try await invoke(answering: .json("not json", status: 500))
            Issue.record("Expected the call to throw")
        } catch BackendError.server(let message) {
            #expect(!message.isEmpty)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
