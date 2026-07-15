/// The outcome of running one ``EvalScorer`` against a captured trace.
public struct EvalResult: Sendable, Equatable {
    public let scorerName: String
    public let passed: Bool
    public let reason: String?

    public init(scorerName: String, passed: Bool, reason: String?) {
        self.scorerName = scorerName
        self.passed = passed
        self.reason = reason
    }
}

/// The combined outcome of running every ``EvalScorer`` an ``EvalGate`` was
/// given against the same captured trace.
public struct EvalGateReport: Sendable, Equatable {
    public let results: [EvalResult]

    public init(results: [EvalResult]) {
        self.results = results
    }

    /// `true` only if every scorer passed.
    public var passed: Bool {
        results.allSatisfy(\.passed)
    }

    public var failedResults: [EvalResult] {
        results.filter { !$0.passed }
    }
}
