import Foundation

/// A single unit of traced work: an LLM call, a tool invocation, an agent
/// step, or any other operation worth recording. Spans link to a parent via
/// ``parentID`` so a full call tree can be reconstructed after the fact.
public struct Span: Sendable, Equatable, Identifiable {
    public let id: UUID
    public let name: String
    public let kind: SpanKind
    public let parentID: UUID?
    public let startTime: Date
    public var endTime: Date?
    public var attributes: [String: String]
    public var status: SpanStatus

    public init(
        id: UUID = UUID(),
        name: String,
        kind: SpanKind = .custom,
        parentID: UUID? = nil,
        startTime: Date,
        endTime: Date? = nil,
        attributes: [String: String] = [:],
        status: SpanStatus = .unset
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.parentID = parentID
        self.startTime = startTime
        self.endTime = endTime
        self.attributes = attributes
        self.status = status
    }

    /// Wall-clock duration in milliseconds, or `nil` if the span hasn't ended.
    public var durationMs: Double? {
        guard let endTime else { return nil }
        return endTime.timeIntervalSince(startTime) * 1000
    }

    /// `true` when this span has no parent, i.e. it's the root of its trace.
    public var isRoot: Bool {
        parentID == nil
    }
}
