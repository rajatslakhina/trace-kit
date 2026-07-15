import XCTest
@testable import TraceKit

private struct StubScorer: EvalScorer {
    let name: String
    let passed: Bool

    func evaluate(_ spans: [Span]) async -> EvalResult {
        EvalResult(scorerName: name, passed: passed, reason: passed ? nil : "stub failure")
    }
}

final class EvalGateTests: XCTestCase {
    func testGatePassesWhenAllScorersPass() async {
        let gate = EvalGate()
        let report = await gate.run([], scorers: [StubScorer(name: "a", passed: true), StubScorer(name: "b", passed: true)])
        XCTAssertTrue(report.passed)
        XCTAssertTrue(report.failedResults.isEmpty)
        XCTAssertEqual(report.results.count, 2)
    }

    func testGateFailsWhenAnyScorerFails() async {
        let gate = EvalGate()
        let report = await gate.run([], scorers: [StubScorer(name: "a", passed: true), StubScorer(name: "b", passed: false)])
        XCTAssertFalse(report.passed)
        XCTAssertEqual(report.failedResults.map(\.scorerName), ["b"])
    }

    func testGateWithNoScorersPasses() async {
        let gate = EvalGate()
        let report = await gate.run([], scorers: [])
        XCTAssertTrue(report.passed)
        XCTAssertTrue(report.results.isEmpty)
    }
}
