/// An actor-isolated quality gate: runs a set of ``EvalScorer``s against a
/// captured trace and returns the combined ``EvalGateReport``. Wire this into
/// CI, or run it live against a `Tracer`'s output, to turn traces into
/// enforced pass/fail checks instead of logs nobody reads.
public actor EvalGate {
    public init() {}

    public func run(_ spans: [Span], scorers: [any EvalScorer]) async -> EvalGateReport {
        var results: [EvalResult] = []
        for scorer in scorers {
            results.append(await scorer.evaluate(spans))
        }
        return EvalGateReport(results: results)
    }
}
