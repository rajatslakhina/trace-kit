import Foundation
import TraceKit

func formatStatus(_ status: SpanStatus) -> String {
    switch status {
    case .unset:
        return "UNSET"
    case .ok:
        return "OK"
    case .error(let message):
        return "ERROR (\(message))"
    }
}

func printSpan(_ span: Span, indent: Int) {
    let pad = String(repeating: "  ", count: indent)
    let duration = span.durationMs.map { String(format: "%.0fms", $0) } ?? "n/a"
    print("\(pad)- [\(span.kind.rawValue)] \(span.name) — \(formatStatus(span.status)), \(duration)")
}

enum DemoToolError: Error, CustomStringConvertible {
    case rateLimited

    var description: String { "rate limited by simulated weather API" }
}

func recordSuccessfulTrace(using tracer: Tracer) async -> UUID {
    await tracer.withSpan(name: "agent.compareWeather", kind: .agentStep) { agentSpanID in
        _ = await tracer.withSpan(
            name: "tool.getWeather(Austin)",
            kind: .toolCall,
            parentID: agentSpanID
        ) { _ in
            "72F, sunny"
        }

        _ = await tracer.withSpan(
            name: "llm.compare",
            kind: .llmCall,
            parentID: agentSpanID,
            attributes: ["provider": "on-device"]
        ) { _ in
            "Austin is warmer than the forecast."
        }

        return agentSpanID
    }
}

func recordFailingTrace(using tracer: Tracer) async -> UUID {
    let failingRootID = await tracer.startSpan(name: "agent.bookFlight", kind: .agentStep)
    do {
        _ = try await tracer.withSpan(
            name: "tool.getWeather(Boston)",
            kind: .toolCall,
            parentID: failingRootID
        ) { _ -> String in
            throw DemoToolError.rateLimited
        }
    } catch {
        print("  (expected) tool call failed: \(error)")
    }
    await tracer.endSpan(failingRootID, status: .error("downstream tool call failed"))
    return failingRootID
}

func printTraceTree(_ spans: [Span]) {
    for span in spans {
        printSpan(span, indent: span.isRoot ? 0 : 1)
    }
}

func runEvalGate(_ gate: EvalGate, label: String, trace: [Span], scorers: [any EvalScorer]) async -> EvalGateReport {
    let report = await gate.run(trace, scorers: scorers)
    print("  \(label) — passed: \(report.passed)")
    for result in report.results {
        print("    [\(result.scorerName)] passed=\(result.passed) reason=\(result.reason ?? "-")")
    }
    return report
}

@main
struct Demo {
    static func main() async {
        print("== TraceKit demo ==\n")

        let exporter = InMemorySpanExporter()
        let tracer = Tracer(clock: IncrementingTraceClock(stepSeconds: 0.05), exporters: [exporter])

        print("--- 1. Recording a nested agent trace ---")
        let rootID = await recordSuccessfulTrace(using: tracer)

        print("--- 2. A second, independent trace with a failing tool call ---")
        let failingRootID = await recordFailingTrace(using: tracer)

        print("\n--- 3. Reconstructed trace tree (trace 1) ---")
        let trace1 = await tracer.trace(rootID: rootID)
        printTraceTree(trace1)

        print("\n--- 4. Reconstructed trace tree (trace 2, contains a failure) ---")
        let trace2 = await tracer.trace(rootID: failingRootID)
        printTraceTree(trace2)

        print("\n--- 5. Eval gate over both traces ---")
        let gate = EvalGate()
        let scorers: [any EvalScorer] = [NoErrorSpansScorer(), MaxDurationScorer(maxDurationMs: 500)]
        let report1 = await runEvalGate(gate, label: "trace 1", trace: trace1, scorers: scorers)
        let report2 = await runEvalGate(gate, label: "trace 2", trace: trace2, scorers: scorers)

        let allSpans = await tracer.completedSpans
        let exported = await exporter.exportedSpans
        print("\n== Summary: \(allSpans.count) spans completed, \(exported.count) exported, " +
            "trace 1 gate \(report1.passed ? "PASSED" : "FAILED"), " +
            "trace 2 gate \(report2.passed ? "PASSED" : "FAILED") ==")
    }
}
