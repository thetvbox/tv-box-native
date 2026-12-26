import Foundation
import Synchronization
import Testing
@testable import TVBoxData

struct PaginationTests {
    private func page(_ range: Range<Int>, total: Int?) -> Page<Int> {
        Page(rows: Array(range), totalCount: total)
    }

    @Test func aSinglePageIsReturnedAsIs() async throws {
        let rows = try await Pagination.fetchAll(maxRows: 100, pageSize: 10) { _, _ in page(0..<5, total: 5) }
        #expect(rows == [0, 1, 2, 3, 4])
    }

    @Test func remainingPagesAreFetchedInOrder() async throws {
        let rows = try await Pagination.fetchAll(maxRows: 100, pageSize: 10) { from, to in
            page(from..<min(to + 1, 25), total: 25)
        }
        #expect(rows == Array(0..<25))
    }

    @Test func theRequestedCapLimitsWhatIsFetched() async throws {
        let ranges = Mutex<[ClosedRange<Int>]>([])
        let rows = try await Pagination.fetchAll(maxRows: 15, pageSize: 10) { from, to in
            ranges.withLock { $0.append(from...to) }
            return page(from..<(to + 1), total: 50)
        }
        #expect(rows == Array(0..<15))
        #expect(ranges.withLock { $0.sorted { $0.lowerBound < $1.lowerBound } } == [0...9, 10...14])
    }

    @Test func aServerThatDoesNotCountStopsAfterTheFirstPage() async throws {
        let calls = Mutex(0)
        let rows = try await Pagination.fetchAll(maxRows: 100, pageSize: 10) { _, _ in
            calls.withLock { $0 += 1 }
            return page(0..<10, total: nil)
        }
        #expect(rows.count == 10)
        #expect(calls.withLock { $0 } == 1)
    }

    @Test func aZeroCapFetchesNothing() async throws {
        let rows = try await Pagination.fetchAll(maxRows: 0, pageSize: 10) { _, _ in
            Issue.record("Nothing should be fetched")
            return page(0..<0, total: 0)
        }
        #expect(rows.isEmpty)
    }

    @Test func aFailingPageFailsTheWholeFetch() async {
        await #expect(throws: DataError.invalidResponse) {
            try await Pagination.fetchAll(maxRows: 100, pageSize: 10) { from, to in
                if from > 0 { throw DataError.invalidResponse }
                return page(from..<(to + 1), total: 30)
            }
        }
    }

    @Test func thePageSizeDefaultsToPostgrestsCap() async throws {
        let sizes = Mutex<[Int]>([])
        _ = try await Pagination.fetchAll(maxRows: 5_000) { from, to in
            sizes.withLock { $0.append(to - from + 1) }
            return page(0..<1, total: 1)
        }
        #expect(sizes.withLock { $0 } == [DataLimits.postgrestMaxRowsPerRequest])
    }
}
