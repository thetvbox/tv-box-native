import Foundation

/// One page of rows and, when the server reported it, how many rows match in total.
public nonisolated struct Page<Row: Sendable>: Sendable {
    public let rows: [Row]
    public let totalCount: Int?

    public init(rows: [Row], totalCount: Int?) {
        self.rows = rows
        self.totalCount = totalCount
    }
}

/// Reads past PostgREST's per-request row cap by fetching the remaining pages in parallel.
public nonisolated enum Pagination {
    public static func fetchAll<Row: Sendable>(
        maxRows: Int,
        pageSize: Int = DataLimits.postgrestMaxRowsPerRequest,
        fetchPage: @escaping @Sendable (_ from: Int, _ to: Int) async throws -> Page<Row>
    ) async throws -> [Row] {
        guard maxRows > 0 else { return [] }

        let firstSize = min(pageSize, maxRows)
        let first = try await fetchPage(0, firstSize - 1)
        let total = min(first.totalCount ?? first.rows.count, maxRows)
        guard first.rows.count < total else { return first.rows }

        let offsets = Array(stride(from: firstSize, to: total, by: pageSize))
        let rest = try await withThrowingTaskGroup(of: (Int, [Row]).self) { group in
            for offset in offsets {
                let size = min(pageSize, maxRows - offset)
                group.addTask { (offset, try await fetchPage(offset, offset + size - 1).rows) }
            }
            var pages: [(Int, [Row])] = []
            for try await page in group { pages.append(page) }
            return pages.sorted { $0.0 < $1.0 }.flatMap(\.1)
        }
        return first.rows + rest
    }
}
