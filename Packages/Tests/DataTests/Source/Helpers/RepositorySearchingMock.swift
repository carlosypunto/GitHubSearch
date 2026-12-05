import Foundation
import Synchronization
import Domain

/// Mock of `RepositorySearching` with a replaceable result that records every received query.
/// `Sendable` without `@unchecked`: all stored properties are `let` and the mutable state lives in `Mutex`es.
final class RepositorySearchingMock: RepositorySearching {
    private let result: Mutex<Result<[Repository], RepositorySearchError>>
    private let queries = Mutex<[String]>([])

    var receivedQueries: [String] { queries.withLock { $0 } }

    init(result: Result<[Repository], RepositorySearchError>) {
        self.result = Mutex(result)
    }

    func setResult(_ newResult: Result<[Repository], RepositorySearchError>) {
        result.withLock { $0 = newResult }
    }

    func search(query: String) async throws(RepositorySearchError) -> [Repository] {
        queries.withLock { $0.append(query) }
        return try result.withLock { $0 }.get()
    }
}
