import Synchronization

final class RequestLog: Sendable {
    private let entries = Mutex<[RecordedRequest]>([])

    var all: [RecordedRequest] {
        entries.withLock { $0 }
    }

    func append(_ request: RecordedRequest) {
        entries.withLock { $0.append(request) }
    }
}
