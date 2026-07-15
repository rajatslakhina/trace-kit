import XCTest
@testable import TraceKit

final class TraceClockTests: XCTestCase {
    func testSystemTraceClockReturnsRecentDate() {
        let clock = SystemTraceClock()
        let before = Date()
        let now = clock.now()
        let after = Date()
        XCTAssertTrue(now >= before && now <= after)
    }

    func testIncrementingTraceClockAdvancesByFixedStep() {
        let clock = IncrementingTraceClock(start: Date(timeIntervalSince1970: 0), stepSeconds: 2)
        let first = clock.now()
        let second = clock.now()
        let third = clock.now()
        XCTAssertEqual(first, Date(timeIntervalSince1970: 0))
        XCTAssertEqual(second.timeIntervalSince(first), 2)
        XCTAssertEqual(third.timeIntervalSince(second), 2)
    }
}
