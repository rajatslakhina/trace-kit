/// What kind of unit of work a ``Span`` represents.
public enum SpanKind: String, Sendable, Equatable, CaseIterable {
    /// A single call to an LLM provider (e.g. via `ProviderGatewayKit`'s `LLMSession`).
    case llmCall
    /// A single tool/function invocation.
    case toolCall
    /// One step of an agent loop (may itself contain an `llmCall` and/or `toolCall`).
    case agentStep
    /// A retrieval/lookup step, e.g. a vector-store or knowledge-base query.
    case retrieval
    /// Anything not covered by the other cases.
    case custom
}
