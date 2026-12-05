import Domain
import Synchronization

/// `RepositorySearching` whose answer is scripted per call by `handler`.
/// Records every query and announces it through `startedQueries`, so a test can wait
/// until a search has really reached the repository.
final class RepositorySearchingStub: RepositorySearching {
    typealias Handler = @Sendable (_ query: String, _ call: Int) async throws(RepositorySearchError) -> [Repository]

    let startedQueries: AsyncStream<String>

    private let handler: Handler
    private let queries = Mutex<[String]>([])
    private let startedContinuation: AsyncStream<String>.Continuation

    var receivedQueries: [String] { queries.withLock { $0 } }

    init(handler: @escaping Handler) {
        self.handler = handler
        (startedQueries, startedContinuation) = AsyncStream.makeStream(of: String.self)
    }

    func search(query: String) async throws(RepositorySearchError) -> [Repository] {
        let call = queries.withLock { queries in
            queries.append(query)
            return queries.count - 1
        }
        startedContinuation.yield(query)
        return try await handler(query, call)
    }

    /// Waits until the next search reaches the repository.
    func waitForNextSearch() async {
        for await _ in startedQueries { return }
    }

    /// Waits without reacting to cancellation, like a response that is already on its way
    /// (an unstructured task does not inherit the caller's cancellation).
    static func uncancellableDelay(_ duration: Duration) async {
        await Task { try? await Task.sleep(for: duration) }.value
    }
}
