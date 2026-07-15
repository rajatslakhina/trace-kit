# TraceKit

Actor-based **tracing and trace-to-eval observability** for Swift LLM apps:
nested `Span`s for LLM calls, tool calls, and agent steps, pluggable
exporters, and an `EvalGate` that turns a captured trace into an enforced
pass/fail verdict. It pairs with
[`ProviderGatewayKit`](https://github.com/rajatslakhina/foundation-model-provider-gateway)
and the other kits in this ecosystem — wrap any routed call, tool dispatch,
or `AgentLoopKit` step in a span, then score the resulting trace before it
ships.

![Architecture](Screenshots/architecture.svg)

## Why this exists

2026's dominant applied-AI engineering theme isn't just "log the LLM call" —
it's structured tracing across LLM calls, tool invocations, and agent
handoffs, with nested spans that preserve parent/child relationships, feeding
an evaluation layer that scores production traces and turns failures into
regression tests. Tracing tells you what happened; eval gates tell you
whether it was good. Nothing else in this ecosystem does either: `TokenMeterKit`
meters cost, `GuardrailKit` screens content, but neither one records *what
called what* or lets a CI pipeline fail a build on a bad trace. `TraceKit` is
that layer.

## Features

- `Tracer` — the `actor` entry point: `startSpan`/`endSpan` for manual control, or `withSpan(name:kind:parentID:operation:)` to wrap an `async throws` operation and have it close itself `.ok` or `.error` automatically, rethrowing either way.
- `Span` — id, name, `SpanKind` (`.llmCall` / `.toolCall` / `.agentStep` / `.retrieval` / `.custom`), `parentID`, start/end time, `attributes`, `SpanStatus`; `durationMs` and `isRoot` are computed.
- `Tracer.trace(rootID:)` — reconstructs the full nested trace (root + every descendant reachable through `parentID`) from completed spans, sorted by start time.
- `SpanExporter` — a one-method protocol plus the built-in `InMemorySpanExporter` actor; every completed span is forwarded to every configured exporter, so nothing is lost silently.
- `EvalScorer` / `EvalGate` — the trace-to-eval seam: `EvalGate` (an `actor`) runs a set of `EvalScorer`s against a captured `[Span]` and returns an `EvalGateReport` (`passed`, `failedResults`). Built-in scorers: `NoErrorSpansScorer` and `MaxDurationScorer(maxDurationMs:)`.
- `TraceClock` — an injectable time source; `SystemTraceClock` for real use, `IncrementingTraceClock` for deterministic, non-flaky span durations in tests.

## Installation

Add the package to your `Package.swift`:

```swift
.package(url: "https://github.com/rajatslakhina/trace-kit.git", from: "1.0.0")
```

Then add `"TraceKit"` to your target's dependencies.

## Usage

```swift
import TraceKit

let exporter = InMemorySpanExporter()
let tracer = Tracer(exporters: [exporter])

// Wrap a multi-step agent turn: the closure gets the new span's id, so
// nested tool/LLM calls can parent themselves under it.
let rootID = await tracer.withSpan(name: "agent.compareWeather", kind: .agentStep) { agentID in
    let weather = try await tracer.withSpan(name: "tool.getWeather", kind: .toolCall, parentID: agentID) { _ in
        try await weatherTool.call(city: "Austin")
    }
    return try await tracer.withSpan(name: "llm.compare", kind: .llmCall, parentID: agentID) { _ in
        try await session.send("Compare this to the forecast: \(weather)")
    }
}

// Reconstruct the whole nested trace, then score it.
let trace = await tracer.trace(rootID: rootID)
let gate = EvalGate()
let report = await gate.run(trace, scorers: [NoErrorSpansScorer(), MaxDurationScorer(maxDurationMs: 2000)])

if !report.passed {
    for failure in report.failedResults {
        print("eval failed: \(failure.scorerName) — \(failure.reason ?? "")")
    }
}
```

## Demo

A runnable command-line demo is included:

```bash
swift run TraceKitDemo
```

It records two traces through a simulated agent — one where a nested tool
call and LLM call both succeed, one where a tool call fails and the failure
propagates to its parent span — reconstructs both trace trees, then runs an
`EvalGate` over each:

![Demo output](Screenshots/demo.svg)

## Quality

- **Build:** `swift build` — clean, zero warnings.
- **Tests:** `swift test` — 29 tests, full XCTest suite.
- **Coverage:** 100% line/function/region coverage of the `TraceKit` library target.
- **Lint:** `swiftlint lint --strict` — zero violations.

![Test, coverage and lint results](Screenshots/tests.svg)

## Architecture

`TraceKit` follows the same protocol-oriented, actor-based design as the rest
of this ecosystem:

- **Value types** (`Span`, `SpanKind`, `SpanStatus`, `EvalResult`, `EvalGateReport`) are immutable-by-default and `Sendable`.
- **Actors** (`Tracer`, `EvalGate`, `InMemorySpanExporter`) own the only mutable state — open spans, completed spans, and in-memory export buffers never leak outside actor isolation.
- **Protocols** (`SpanExporter`, `EvalScorer`, `TraceClock`) are the integration seams: swap in a real OpenTelemetry/Langfuse exporter, a domain-specific scorer, or a fixed clock for tests, without touching `Tracer` or `EvalGate` themselves.

`Tracer.trace(rootID:)` reconstructs a nested call tree by repeatedly
expanding the set of included span ids from `parentID` links until nothing
new is found — no separate tree data structure to keep in sync, just a
query over the flat list of completed spans. `withSpan` never leaves an open
span behind: any thrown error is captured as `SpanStatus.error` before
rethrowing, so a crashed operation always still produces a complete,
scoreable span.

## License

MIT © 2026 Rajat S. Lakhina. See [LICENSE](LICENSE).
