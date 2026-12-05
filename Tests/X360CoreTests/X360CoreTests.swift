import XCTest
@testable import X360Core

final class X360CoreTests: XCTestCase {
    func testPowerPCStateStartsWithZeroedRegisters() {
        let state = PowerPCState(programCounter: 0x1000)

        XCTAssertEqual(state.programCounter, 0x1000)
        XCTAssertEqual(state.gpr.count, 32)
        XCTAssertTrue(state.gpr.allSatisfy { $0 == 0 })
    }

    func testGeneralPurposeRegisterCanBeUpdated() {
        var state = PowerPCState()
        state[register: 3] = 0x1234

        XCTAssertEqual(state[register: 3], 0x1234)
    }

    func testGuestMemoryUsesBigEndianWords() throws {
        var memory = GuestMemory(size: 16)
        try memory.writeUInt32(0x1234_ABCD, at: 4)

        XCTAssertEqual(try memory.readUInt32(at: 4), 0x1234_ABCD)
        XCTAssertEqual(try memory.readByte(at: 4), 0x12)
        XCTAssertEqual(try memory.readByte(at: 7), 0xCD)
    }

    func testGuestMemoryRejectsOutOfBoundsAccess() {
        var memory = GuestMemory(size: 4)

        XCTAssertThrowsError(try memory.readUInt32(at: 1))
        XCTAssertThrowsError(try memory.writeByte(0xFF, at: -1))
    }
}
