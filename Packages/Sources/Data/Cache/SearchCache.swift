import Foundation
import Domain

/// In-memory search results cache keyed by query, with a time-to-live and an injected clock.
/// The query is used as is: it arrives already normalized from Domain.
actor SearchCache {
    private struct Entry {
        let repositories: [Repository]
        let storedAt: Date
    }

    private let ttl: TimeInterval
    private let now: @Sendable () -> Date
    private var entries: [String: Entry] = [:]

    init(ttl: TimeInterval = 180, now: @escaping @Sendable () -> Date = { Date() }) {
        self.ttl = ttl
        self.now = now
    }

    // MARK: - Access

    // Methods are synchronous (no `await` inside), so there is no actor reentrancy to reason about.

    /// Returns the stored value while it is valid. An entry expires exactly at `storedAt + ttl`;
    /// expired entries are removed lazily, on lookup.
    func value(for query: String) -> [Repository]? {
        guard let entry = entries[query] else { return nil }
        guard now() < entry.storedAt.addingTimeInterval(ttl) else {
            entries[query] = nil
            return nil
        }
        return entry.repositories
    }

    /// Stores the value, replacing any previous entry and restarting its TTL.
    func store(_ repositories: [Repository], for query: String) {
        entries[query] = Entry(repositories: repositories, storedAt: now())
    }
}
