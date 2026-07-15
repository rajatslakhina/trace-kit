/// Something that scores a captured trace (a `[Span]`, typically from
/// ``Tracer/trace(rootID:)``) and decides whether it passes. This is the
/// trace-to-eval seam: production traces become eval cases, and a scorer
/// turns each one into a pass/fail verdict a CI gate can enforce.
public protocol EvalScorer: Sendable {
    var name: String { get }
    func evaluate(_ spans: [Span]) async -> EvalResult
}
