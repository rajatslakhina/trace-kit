import XCTest
@testable import TraceKit

final class EvalScorerTests: XCTestCase {
    func testNoErrorSpansScorerPassesWhenAllOK() async {
        let spans = [Span(name: "a", startTime: Date(), status: .ok)]
        let result = await NoErrorSpansScorer().evaluate(spans)
        XCTAssertTrue(result.passed)
        XCTAssertNil(result.reason)
    }

    func testNoErrorSpansScorerFailsWhenAnySpanErrored() async {
        let spans = [
            Span(name: "a", startTime: Date(), status: .ok),
            Span(name: "b", startTime: Date(), status: .error("boom"))
        ]
        let result = await NoErrorSpansScorer().evaluate(spans)
        XCTAssertFalse(result.passed)
        XCTAssertEqual(result.reason, "spans errored: b")
    }

    func testMaxDurationScorerPassesWithinBudget() async {
        let start = Date(timeIntervalSince1970: 0)
        var span = Span(name: "a", startTime: start)
        span.endTime = start.addingTimeInterval(0.1)
        let scorer = MaxDurationScorer(maxDurationMs: 500)
        let result = await scorer.evaluate([span])
        XCTAssertTrue(result.passed)
        XCTAssertEqual(scorer.name, "max-duration-500ms")
    }

    func testMaxDurationScorerFailsOverBudget() async {
        let start = Date(timeIntervalSince1970: 0)
        var span = Span(name: "slow", startTime: start)
        span.endTime = start.addingTimeInterval(2)
        let scorer = MaxDurationScorer(maxDurationMs: 500)
        let result = await scorer.evaluate([span])
        XCTAssertFalse(result.passed)
        XCTAssertEqual(result.reason, "spans exceeded 500ms: slow")
    }

    func testMaxDurationScorerTreatsUnendedSpanAsZeroDuration() async {
        let span = Span(name: "open", startTime: Date())
        let result = await MaxDurationScorer(maxDurationMs: 0).evaluate([span])
        XCTAssertTrue(result.passed)
    }
}
