import XCTest
@testable import TraceKit

final class SpanExporterTests: XCTestCase {
    func testInMemoryExporterKeepsSpansInOrder() async {
        let exporter = InMemorySpanExporter()
        let first = Span(name: "first", startTime: Date(timeIntervalSince1970: 0))
        let second = Span(name: "second", startTime: Date(timeIntervalSince1970: 1))

        await exporter.export(first)
        await exporter.export(second)

        let exported = await exporter.exportedSpans
        XCTAssertEqual(exported.map(\.name), ["first", "second"])
    }

    func testInMemoryExporterStartsEmpty() async {
        let exporter = InMemorySpanExporter()
        let exported = await exporter.exportedSpans
        XCTAssertTrue(exported.isEmpty)
    }
}
