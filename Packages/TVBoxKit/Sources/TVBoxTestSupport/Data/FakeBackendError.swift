import Foundation

/// A failure a fake backend raises for rows it was told to reject.
public enum FakeBackendError: Error, Sendable {
    case rejected
}
