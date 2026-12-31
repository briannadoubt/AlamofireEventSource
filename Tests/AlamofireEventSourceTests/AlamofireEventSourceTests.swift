import XCTest
@testable import AlamofireEventSource

final class AlamofireEventSourceTests: XCTestCase {
    func testCRLFEvents() throws {
        let serializer = EventSourceSerializer()
        let messages = try serializer.serialize(Data("id: 1\r\nevent: update\r\ndata: hello\r\ndata: world\r\n\r\n".utf8))
        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages.first?.id, "1")
        XCTAssertEqual(messages.first?.event, "update")
        XCTAssertEqual(messages.first?.data, "hello\nworld")
    }

    func testCRLFSplitAcrossChunks() throws {
        let serializer = EventSourceSerializer()
        XCTAssertTrue(try serializer.serialize(Data("data: café\r".utf8)).isEmpty)
        XCTAssertTrue(try serializer.serialize(Data("\n".utf8)).isEmpty)
        let first = try serializer.serialize(Data("\r".utf8))
        XCTAssertEqual(first.map(\.data), ["café"])
        let second = try serializer.serialize(Data("\ndata: next\r\n\r\n".utf8))
        XCTAssertEqual(second.map(\.data), ["next"])
    }

    func testMixedLineEndingsAndBytewiseChunks() throws {
        let serializer = EventSourceSerializer()
        let input = "data: α\r\ndata: β\n\rdata: γ\r\rdata: δ\n\n"
        var messages = [EventSourceMessage]()
        for byte in input.utf8 {
            messages += try serializer.serialize(Data([byte]))
        }
        XCTAssertEqual(messages.map(\.data), ["α\nβ", "γ", "δ"])
    }

    func testLFEventsRemainSupported() throws {
        let serializer = EventSourceSerializer()
        XCTAssertTrue(try serializer.serialize(Data("data: first\n".utf8)).isEmpty)
        let messages = try serializer.serialize(Data("\ndata: second\n\n".utf8))
        XCTAssertEqual(messages.map(\.data), ["first", "second"])
    }

    func testCustomDelimiterRemainsByteExact() throws {
        let serializer = EventSourceSerializer(delimiter: Data("\r\nEND\r\n".utf8))
        XCTAssertTrue(try serializer.serialize(Data("data: first\r\nEN".utf8)).isEmpty)
        let messages = try serializer.serialize(Data("D\r\n".utf8))
        XCTAssertEqual(messages.count, 1)
    }

    func testDecodableCRLFEvent() throws {
        let serializer = DecodableEventSourceSerializer<Int>()
        let messages = try serializer.serialize(Data("data: 42\r\n\r\n".utf8))
        XCTAssertEqual(messages.map(\.data), [42])
    }
}
