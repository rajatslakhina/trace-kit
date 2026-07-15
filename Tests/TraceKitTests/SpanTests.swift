import XCTest
@testable import TraceKit

final class SpanTests: XCTestCase {
    func testDurationMsIsNilWhenNotEnded() {
        let span = Span(name: "op", startTime: Date(timeIntervalSince1970: 0))
        XCTAssertNil(span.durationMs)
    }

    func testDurationMsComputesElapsedMilliseconds() {
        let start = Date(timeIntervalSince1970: 0)
        let end = start.addingTimeInterval(1.5)
        var span = Span(name: "op", startTime: start)
        span.endTime = end
        XCTAssertEqual(span.durationMs, 1500)
    }

    func testIsRootTrueWithoutParent() {
        let span = Span(name: "op", startTime: Date())
        XCTAssertTrue(span.isRoot)
    }

    func testIsRootFalseWithParent() {
        let span = Span(name: "op", parentID: UUID(), startTime: Date())
        XCTAssertFalse(span.isRoot)
    }

    func testDefaultKindIsCustom() {
        let span = Span(name: "op", startTime: Date())
        XCTAssertEqual(span.kind, .custom)
    }

    func testDefaultStatusIsUnset() {
        let span = Span(name: "op", startTime: Date())
        XCTAssertEqual(span.status, .unset)
    }

    func testSpanKindAllCasesAreDistinct() {
        XCTAssertEqual(SpanKind.allCases.count, Set(SpanKind.allCases.map(\.rawValue)).count)
    }

    func testSpanStatusEqualityIncludesErrorMessage() {
        XCTAssertEqual(SpanStatus.error("a"), SpanStatus.error("a"))
        XCTAssertNotEqual(SpanStatus.error("a"), SpanStatus.error("b"))
        XCTAssertNotEqual(SpanStatus.ok, SpanStatus.unset)
    }
}
