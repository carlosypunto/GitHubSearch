import Foundation
import Synchronization

/// Manually advanced clock for tests. Pass `clock.now` wherever a `@Sendable () -> Date` is expected.
/// `Sendable` without `@unchecked`: the only stored property is a `Mutex`.
final class TestClock: Sendable {
    private let date: Mutex<Date>

    init(_ date: Date = Date(timeIntervalSince1970: 1_796_469_000)) {
        self.date = Mutex(date)
    }

    @Sendable func now() -> Date {
        date.withLock { $0 }
    }

    func advance(by interval: TimeInterval) {
        date.withLock { $0 = $0.addingTimeInterval(interval) }
    }
}
