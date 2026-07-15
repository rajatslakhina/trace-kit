/// The outcome of a completed ``Span``.
public enum SpanStatus: Sendable, Equatable {
    /// The span hasn't finished yet.
    case unset
    /// The span's operation completed successfully.
    case ok
    /// The span's operation failed; `message` is a human-readable description.
    case error(String)
}
