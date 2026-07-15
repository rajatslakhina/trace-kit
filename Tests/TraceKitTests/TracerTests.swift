import XCTest
@testable import TraceKit

private struct DemoError: Error, Equatable {}

final class TracerTests: XCTestCase {
    func testStartAndEndSpanRecordsCompletedSpan() async {
        let tracer = Tracer(clock: IncrementingTraceClock())
        let id = await tracer.startSpan(name: "op", kind: .llmCall)
        await tracer.endSpan(id, status: .ok)

        let completed = await tracer.completedSpans
        XCTAssertEqual(completed.count, 1)
        XCTAssertEqual(completed[0].name, "op")
        XCTAssertEqual(completed[0].kind, .llmCall)
        XCTAssertEqual(completed[0].status, .ok)
        XCTAssertNotNil(completed[0].endTime)
    }

    func testEndSpanMergesFinalAttributes() async {
        let tracer = Tracer(clock: IncrementingTraceClock())
        let id = await tracer.startSpan(name: "op", attributes: ["a": "1"])
        await tracer.endSpan(id, attributes: ["b": "2"])

        let completed = await tracer.completedSpans
        XCTAssertEqual(completed[0].attributes, ["a": "1", "b": "2"])
    }

    func testEndSpanOnUnknownIDIsANoOp() async {
        let tracer = Tracer(clock: IncrementingTraceClock())
        await tracer.endSpan(UUID(), status: .ok)
        let completed = await tracer.completedSpans
        XCTAssertTrue(completed.isEmpty)
    }

    func testWithSpanReturnsOperationResultAndMarksOK() async {
        let tracer = Tracer(clock: IncrementingTraceClock())
        let result = await tracer.withSpan(name: "op") { _ in 42 }
        XCTAssertEqual(result, 42)

        let completed = await tracer.completedSpans
        XCTAssertEqual(completed[0].status, .ok)
    }

    func testWithSpanMarksErrorAndRethrowsOnFailure() async {
        let tracer = Tracer(clock: IncrementingTraceClock())
        do {
            _ = try await tracer.withSpan(name: "op") { (_: UUID) -> Int in
                throw DemoError()
            }
            XCTFail("expected withSpan to rethrow")
        } catch {
            XCTAssertTrue(error is DemoError)
        }

        let completed = await tracer.completedSpans
        guard case .error = completed[0].status else {
            return XCTFail("expected error status")
        }
    }

    func testTraceReconstructsNestedChildren() async {
        let tracer = Tracer(clock: IncrementingTraceClock())
        let rootID = await tracer.startSpan(name: "root", kind: .agentStep)
        let childID = await tracer.startSpan(name: "child", kind: .toolCall, parentID: rootID)
        let grandchildID = await tracer.startSpan(name: "grandchild", kind: .llmCall, parentID: childID)
        await tracer.endSpan(grandchildID)
        await tracer.endSpan(childID)
        await tracer.endSpan(rootID)

        let trace = await tracer.trace(rootID: rootID)
        XCTAssertEqual(trace.map(\.name), ["root", "child", "grandchild"])
    }

    func testTraceExcludesUnrelatedSpans() async {
        let tracer = Tracer(clock: IncrementingTraceClock())
        let rootID = await tracer.startSpan(name: "root")
        let otherRootID = await tracer.startSpan(name: "unrelated-root")
        await tracer.endSpan(rootID)
        await tracer.endSpan(otherRootID)

        let trace = await tracer.trace(rootID: rootID)
        XCTAssertEqual(trace.map(\.name), ["root"])
    }

    func testTraceOnUnknownRootReturnsEmpty() async {
        let tracer = Tracer(clock: IncrementingTraceClock())
        let trace = await tracer.trace(rootID: UUID())
        XCTAssertTrue(trace.isEmpty)
    }

    func testExporterReceivesEveryCompletedSpan() async {
        let exporter = InMemorySpanExporter()
        let tracer = Tracer(clock: IncrementingTraceClock(), exporters: [exporter])
        _ = await tracer.withSpan(name: "op") { _ in "done" }

        let exported = await exporter.exportedSpans
        XCTAssertEqual(exported.count, 1)
        XCTAssertEqual(exported[0].name, "op")
    }
}
