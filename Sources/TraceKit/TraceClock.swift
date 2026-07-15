import Foundation

/// An injectable source of the current time, so ``Span`` timestamps are
/// deterministic and testable rather than tied to the wall clock.
public protocol TraceClock: Sendable {
    func now() -> Date
}

/// A ``TraceClock`` backed by the real system clock.
public struct SystemTraceClock: TraceClock, Sendable {
    public init() {}

    public func now() -> Date {
        Date()
    }
}

/// A deterministic ``TraceClock`` that advances by a fixed step every time
/// ``now()`` is called, so span durations in tests are predictable instead of
/// racing the real wall clock. Safe for concurrent use via an internal lock.
public final class IncrementingTraceClock: TraceClock, @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date
    private let step: TimeInterval

    public init(start: Date = Date(timeIntervalSince1970: 0), stepSeconds: TimeInterval = 1) {
        self.current = start
        self.step = stepSeconds
    }

    public func now() -> Date {
        lock.lock()
        defer { lock.unlock() }
        let value = current
        current = current.addingTimeInterval(step)
        return value
    }
}
