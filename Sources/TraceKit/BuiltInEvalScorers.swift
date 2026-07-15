/// Fails a trace if any span in it ended with a ``SpanStatus/error(_:)`` status.
public struct NoErrorSpansScorer: EvalScorer {
    public var name: String { "no-error-spans" }

    public init() {}

    public func evaluate(_ spans: [Span]) async -> EvalResult {
        let errored = spans.filter {
            if case .error = $0.status { return true }
            return false
        }
        guard !errored.isEmpty else {
            return EvalResult(scorerName: name, passed: true, reason: nil)
        }
        let names = errored.map(\.name).joined(separator: ", ")
        return EvalResult(scorerName: name, passed: false, reason: "spans errored: \(names)")
    }
}

/// Fails a trace if any span in it took longer than `maxDurationMs` to complete.
public struct MaxDurationScorer: EvalScorer {
    public let maxDurationMs: Double

    public var name: String { "max-duration-\(Int(maxDurationMs))ms" }

    public init(maxDurationMs: Double) {
        self.maxDurationMs = maxDurationMs
    }

    public func evaluate(_ spans: [Span]) async -> EvalResult {
        let offenders = spans.filter { ($0.durationMs ?? 0) > maxDurationMs }
        guard !offenders.isEmpty else {
            return EvalResult(scorerName: name, passed: true, reason: nil)
        }
        let names = offenders.map(\.name).joined(separator: ", ")
        return EvalResult(scorerName: name, passed: false, reason: "spans exceeded \(Int(maxDurationMs))ms: \(names)")
    }
}
