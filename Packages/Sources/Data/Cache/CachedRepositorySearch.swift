import Foundation
import Domain

/// `RepositorySearching` decorator that serves valid cached results or falls back to `remote`.
/// the mutable state lives in the `SearchCache` actor, for this a `struct` is enough
public struct CachedRepositorySearch: RepositorySearching {
    private let remote: any RepositorySearching
    private let cache: SearchCache

    public init(
        remote: any RepositorySearching,
        ttl: TimeInterval = 180,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.init(remote: remote, cache: SearchCache(ttl: ttl, now: now))
    }

    init(remote: any RepositorySearching, cache: SearchCache) {
        self.remote = remote
        self.cache = cache
    }

    // MARK: - RepositorySearching

    public func search(query: String) async throws(RepositorySearchError) -> [Repository] {
        if let cached = await cache.value(for: query) {
            return cached
        }

        let repositories = try await remote.search(query: query)
        // if rrors (including `.cancelled`) are thrown before storing
        await cache.store(repositories, for: query)
        return repositories
    }
}
