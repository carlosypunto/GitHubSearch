import Foundation
import Testing
import Domain
@testable import Data

extension SerializedStubbedNetworkTests {
    /// Integration with a real URLSession and `StubURLProtocol`: outgoing request and end-to-end.
    /// Nested in `StubbedNetworkTests`, which serializes every suite sharing the stub's static state.
    @Suite("GitHubRepositorySearch - URLSession")
    struct GitHubRepositorySearchTests {
        private let sut: GitHubRepositorySearch

        init() {
            StubURLProtocol.reset()
            sut = GitHubRepositorySearch(
                session: StubURLProtocol.makeSession(),
                perPage: 30,
                now: { Date(timeIntervalSince1970: 1_795_199_000) }
            )
        }

        // MARK: - Request

        @Test("Builds the request: endpoint, query and headers")
        func sendsExpectedRequest() async throws {
            try stub("search_empty")

            _ = try await sut.search(query: "swift ui")

            let request = try #require(StubURLProtocol.lastRequest.withLock { $0 })
            let url = try #require(request.url)
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []

            #expect(url.host() == "api.github.com")
            #expect(url.path() == "/search/repositories")
            #expect(items.first { $0.name == "q" }?.value == "swift ui")
            #expect(items.first { $0.name == "per_page" }?.value == "30")
            #expect(request.value(forHTTPHeaderField: "Accept") == "application/vnd.github+json")
            #expect(request.value(forHTTPHeaderField: "X-GitHub-Api-Version") == "2022-11-28")
        }

        @Test("Encodes «+» in the query")
        func encodesPlusSign() throws {
            let request = sut.makeRequest(query: "c++")
            let query = try #require(request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?.percentEncodedQuery)

            #expect(query.contains("q=c%2B%2B"))
        }

        // MARK: - End-to-End

        @Test("200 → repositories")
        func returnsRepositories() async throws {
            try stub("search_ok")

            let repositories = try await sut.search(query: "swift")

            #expect(repositories.count == 5)
            #expect(repositories.first?.fullName == "swiftlang/swift")
        }

        @Test("403 with remaining 0 → rateLimited")
        func forbiddenWithoutQuotaIsRateLimited() async throws {
            try stub("search_rate_limited")

            await #expect(throws: RepositorySearchError.rateLimited(retryAfter: Date(timeIntervalSince1970: 1_795_199_390))) {
                try await sut.search(query: "swift")
            }
        }

        @Test("422 → invalidQuery")
        func validationFailedIsInvalidQuery() async throws {
            try stub("search_422")

            await #expect(throws: RepositorySearchError.invalidQuery) {
                try await sut.search(query: "")
            }
        }

        @Test("No connection → network")
        func noConnectionIsNetwork() async {
            StubURLProtocol.stub.withLock { $0 = .init(failure: .notConnectedToInternet) }

            await #expect(throws: RepositorySearchError.network) {
                try await sut.search(query: "swift")
            }
        }

        // MARK: - Helpers

        /// Configures the stub with `<name>.headers` and `<name>.json`.
        private func stub(_ name: String) throws {
            let (status, headers) = try Fixture.headers(name)
            let body = try Fixture.data(name)
            StubURLProtocol.stub.withLock { $0 = .init(status: status, headers: headers, body: body) }
        }
    }
}
