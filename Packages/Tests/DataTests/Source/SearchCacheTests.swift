import Foundation
import Testing
import Domain
@testable import Data

@Suite("SearchCache - expiration")
struct SearchCacheTests {
    private let ttl: TimeInterval = 180
    private let clock = TestClock()
    private let cache: SearchCache

    init() {
        cache = SearchCache(ttl: ttl, now: clock.now)
    }

    // MARK: - Expiration

    @Test("Returns a stored value before the TTL")
    func returnsStoredValueBeforeTTL() async {
        await cache.store([.sample()], for: "swift")

        clock.advance(by: ttl - 1)

        #expect(await cache.value(for: "swift") == [.sample()])
    }

    @Test("Expires a value at the TTL")
    func expiresValueAtTTL() async {
        await cache.store([.sample()], for: "swift")

        clock.advance(by: ttl)

        #expect(await cache.value(for: "swift") == nil)
    }

    @Test("Restarts the TTL when storing again")
    func restartsTTLWhenStoringAgain() async {
        await cache.store([.sample(id: 1)], for: "swift")
        clock.advance(by: ttl - 1)

        await cache.store([.sample(id: 2)], for: "swift")
        clock.advance(by: ttl - 1)

        #expect(await cache.value(for: "swift") == [.sample(id: 2)])
    }

    // MARK: - Keys

    @Test("Returns nil for an unknown query")
    func returnsNilForUnknownQuery() async {
        await cache.store([.sample()], for: "swift")

        #expect(await cache.value(for: "kotlin") == nil)
    }

    @Test("Keeps each query apart")
    func keepsEachQueryApart() async {
        await cache.store([.sample(id: 1, name: "swift")], for: "swift")
        await cache.store([.sample(id: 2, name: "swiftui")], for: "swiftui")

        #expect(await cache.value(for: "swift") == [.sample(id: 1, name: "swift")])
        #expect(await cache.value(for: "swiftui") == [.sample(id: 2, name: "swiftui")])
    }
}
