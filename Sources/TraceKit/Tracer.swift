import Foundation

/// An actor-isolated tracer: opens and closes ``Span``s, keeps every
/// completed span so a trace tree can be reconstructed via ``trace(rootID:)``,
/// and forwards each completed span to every configured ``SpanExporter``.
public actor Tracer {
    private var openSpans: [UUID: Span] = [:]
    private var completed: [Span] = []
    private let clock: any TraceClock
    private let exporters: [any SpanExporter]

    public init(clock: any TraceClock = SystemTraceClock(), exporters: [any SpanExporter] = []) {
        self.clock = clock
        self.exporters = exporters
    }

    /// Opens a new span and returns its id. Pass that id as `parentID` when
    /// starting a child span to build a nested call tree.
    @discardableResult
    public func startSpan(
        name: String,
        kind: SpanKind = .custom,
        parentID: UUID? = nil,
        attributes: [String: String] = [:]
    ) -> UUID {
        let span = Span(
            name: name,
            kind: kind,
            parentID: parentID,
            startTime: clock.now(),
            attributes: attributes
        )
        openSpans[span.id] = span
        return span.id
    }

    /// Closes the span with the given id, merges in any final `attributes`,
    /// records it as completed, and exports it. A no-op if `id` isn't open
    /// (already closed, or never started).
    public func endSpan(
        _ id: UUID,
        status: SpanStatus = .ok,
        attributes: [String: String] = [:]
    ) async {
        guard var span = openSpans.removeValue(forKey: id) else { return }
        span.endTime = clock.now()
        span.status = status
        for (key, value) in attributes {
            span.attributes[key] = value
        }
        completed.append(span)
        for exporter in exporters {
            await exporter.export(span)
        }
    }

    /// Runs `operation` inside a span: starts it, hands the new span's id to
    /// `operation` (so nested work can parent itself under it), then closes
    /// it as `.ok` on success or `.error` (with the thrown error's
    /// description) on failure, rethrowing the error either way.
    public func withSpan<T: Sendable>(
        name: String,
        kind: SpanKind = .custom,
        parentID: UUID? = nil,
        attributes: [String: String] = [:],
        operation: @Sendable (UUID) async throws -> T
    ) async rethrows -> T {
        let id = startSpan(name: name, kind: kind, parentID: parentID, attributes: attributes)
        do {
            let result = try await operation(id)
            await endSpan(id, status: .ok)
            return result
        } catch {
            await endSpan(id, status: .error(String(describing: error)))
            throw error
        }
    }

    /// Every span that has been closed so far, in completion order.
    public var completedSpans: [Span] {
        completed
    }

    /// The full set of completed spans belonging to the trace rooted at
    /// `rootID`: the root span itself (if completed) plus every descendant
    /// reachable by following ``Span/parentID``, sorted by start time.
    public func trace(rootID: UUID) -> [Span] {
        var includedIDs: Set<UUID> = [rootID]
        var didGrow = true
        while didGrow {
            didGrow = false
            for span in completed where !includedIDs.contains(span.id) {
                if let parentID = span.parentID, includedIDs.contains(parentID) {
                    includedIDs.insert(span.id)
                    didGrow = true
                }
            }
        }
        return completed
            .filter { includedIDs.contains($0.id) }
            .sorted { $0.startTime < $1.startTime }
    }
}
