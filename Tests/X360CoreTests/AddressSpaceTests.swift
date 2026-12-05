import XCTest
@testable import X360Core

final class AddressSpaceTests: XCTestCase {
    func testByteCanBeWrittenAndRead() {
        var memory = AddressSpace(size: 16)
        XCTAssertTrue(memory.writeByte(0xAB, at: 3))
        XCTAssertEqual(memory.readByte(at: 3), 0xAB)
    }

    func testOutOfRangeAccessIsRejected() {
        var memory = AddressSpace(size: 4)
        XCTAssertNil(memory.readByte(at: 4))
        XCTAssertFalse(memory.writeByte(1, at: 4))
    }
}
