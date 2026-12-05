import Foundation
import Testing
import Domain
@testable import Data

@Suite("CachedRepositorySearch - caching")
struct CachedRepositorySearchTests {
    private let ttl: TimeInterval = 180
    private let clock = TestClock()

    // MARK: - Cache Usage

    @Test("Miss → remote result is returned and stored")
    func missCallsRemoteAndStoresResult() async throws {
        let remote = RepositorySearchingMock(result: .success([.sample()]))
        let cache = SearchCache(ttl: ttl, now: clock.now)
        let sut = CachedRepositorySearch(remote: remote, cache: cache)

        let repositories = try await sut.search(query: "swift")

        #expect(repositories == [.sample()])
        #expect(remote.receivedQueries == ["swift"])
        #expect(await cache.value(for: "swift") == [.sample()])
    }

    @Test("Valid entry → no remote call")
    func validEntryReturnsCachedValueWithoutCallingRemote() async throws {
        let remote = RepositorySearchingMock(result: .success([.sample()]))
        let sut = makeSUT(remote: remote)
        _ = try await sut.search(query: "swift")
        remote.setResult(.success([.sample(id: 2)]))

        clock.advance(by: ttl - 1)
        let repositories = try await sut.search(query: "swift")

        #expect(repositories == [.sample()])
        #expect(remote.receivedQueries == ["swift"])
    }

    // MARK: - Expiration

    @Test("Expired entry → refreshed from remote")
    func expiredEntryIsRefreshedFromRemote() async throws {
        let remote = RepositorySearchingMock(result: .success([.sample(id: 1)]))
        let sut = makeSUT(remote: remote)
        _ = try await sut.search(query: "swift")
        remote.setResult(.success([.sample(id: 2)]))

        clock.advance(by: ttl)
        let refreshed = try await sut.search(query: "swift")
        let cached = try await sut.search(query: "swift")

        #expect(refreshed == [.sample(id: 2)])
        #expect(cached == [.sample(id: 2)])
        #expect(remote.receivedQueries == ["swift", "swift"])
    }

    // MARK: - Errors

    @Test("Does not cache errors")
    func doesNotCacheErrors() async throws {
        let remote = RepositorySearchingMock(result: .failure(.network))
        let sut = makeSUT(remote: remote)
        await #expect(throws: RepositorySearchError.network) {
            try await sut.search(query: "swift")
        }
        remote.setResult(.success([.sample()]))

        let repositories = try await sut.search(query: "swift")

        #expect(repositories == [.sample()])
        #expect(remote.receivedQueries == ["swift", "swift"])
    }

    // MARK: - Keys

    @Test("Does not normalize the query")
    func doesNotNormalizeQuery() async throws {
        let remote = RepositorySearchingMock(result: .success([.sample()]))
        let sut = makeSUT(remote: remote)

        _ = try await sut.search(query: "Swift")
        _ = try await sut.search(query: "swift")

        // Normalization belongs to Domain: different strings are different keys here.
        #expect(remote.receivedQueries == ["Swift", "swift"])
    }

    // MARK: - Helpers

    private func makeSUT(remote: RepositorySearchingMock) -> CachedRepositorySearch {
        CachedRepositorySearch(remote: remote, ttl: ttl, now: clock.now)
    }
}
