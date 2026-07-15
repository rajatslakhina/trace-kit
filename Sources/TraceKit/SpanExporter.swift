/// Something that can receive completed ``Span``s as they happen. Conform to
/// this to forward spans into a real observability backend (OpenTelemetry
/// collector, Langfuse, a log pipeline, ...); ``InMemorySpanExporter`` is the
/// deterministic, testable default.
public protocol SpanExporter: Sendable {
    func export(_ span: Span) async
}

/// An actor-isolated ``SpanExporter`` that keeps every span it's given in
/// memory, in the order it was exported.
public actor InMemorySpanExporter: SpanExporter {
    private var spans: [Span] = []

    public init() {}

    public func export(_ span: Span) {
        spans.append(span)
    }

    public var exportedSpans: [Span] {
        spans
    }
}
