import Foundation
import Testing
import Domain
@testable import Data

extension SerializedStubbedNetworkTests {
    /// End-to-end with a real URLSession and `StubURLProtocol`: proves a cache hit makes no HTTP request.
    @Suite("CachedRepositorySearch - URLSession")
    struct CachedRepositorySearchURLSessionTests {
        private let sut: CachedRepositorySearch

        init() {
            StubURLProtocol.reset()
            sut = CachedRepositorySearch(
                remote: GitHubRepositorySearch(session: StubURLProtocol.makeSession())
            )
        }

        // MARK: - Cache Usage

        @Test("Valid entry → no HTTP request")
        func validEntryMakesNoHTTPRequest() async throws {
            let (status, headers) = try Fixture.headers("search_ok")
            let body = try Fixture.data("search_ok")
            StubURLProtocol.stub.withLock { $0 = .init(status: status, headers: headers, body: body) }

            let first = try await sut.search(query: "swift")
            #expect(StubURLProtocol.requestCount.withLock { $0 } == 1)

            let second = try await sut.search(query: "swift")
            #expect(StubURLProtocol.requestCount.withLock { $0 } == 1)
            #expect(second == first)
        }
    }
}
