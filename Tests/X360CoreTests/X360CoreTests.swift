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

    func testInterpreterExecutesAddiAndOri() throws {
        var memory = GuestMemory(size: 16)
        try memory.writeUInt32((14 << 26) | (3 << 21) | 7, at: 0)
        try memory.writeUInt32((24 << 26) | (3 << 21) | (4 << 16) | 0x20, at: 4)

        var state = PowerPCState()
        var interpreter = PowerPCInterpreter()
        try interpreter.step(state: &state, memory: &memory)
        try interpreter.step(state: &state, memory: &memory)

        XCTAssertEqual(state[register: 3], 7)
        XCTAssertEqual(state[register: 4], 0x27)
        XCTAssertEqual(state.programCounter, 8)
    }

    func testInterpreterStoresAndLoadsWord() throws {
        var memory = GuestMemory(size: 64)
        try memory.writeUInt32((14 << 26) | (3 << 21) | 0x1234, at: 0)
        try memory.writeUInt32((36 << 26) | (3 << 21) | 16, at: 4)
        try memory.writeUInt32((32 << 26) | (4 << 21) | 16, at: 8)

        var state = PowerPCState()
        var interpreter = PowerPCInterpreter()
        for _ in 0..<3 {
            try interpreter.step(state: &state, memory: &memory)
        }

        XCTAssertEqual(state[register: 4], 0x1234)
        XCTAssertEqual(try memory.readUInt32(at: 16), 0x1234)
        XCTAssertEqual(state.programCounter, 12)
    }

    func testUnsupportedInstructionDoesNotAdvanceProgramCounter() throws {
        var memory = GuestMemory(size: 8)
        try memory.writeUInt32(0, at: 0)
        var state = PowerPCState()
        var interpreter = PowerPCInterpreter()

        XCTAssertThrowsError(try interpreter.step(state: &state, memory: &memory))
        XCTAssertEqual(state.programCounter, 0)
    }

    func testInterpreterExecutesBranchAndLink() throws {
        var memory = GuestMemory(size: 32)
        // bl +8: branch to address 8 and save the return address (4) in LR.
        try memory.writeUInt32((18 << 26) | 8 | 1, at: 0)

        var state = PowerPCState()
        var interpreter = PowerPCInterpreter()
        try interpreter.step(state: &state, memory: &memory)

        XCTAssertEqual(state.programCounter, 8)
        XCTAssertEqual(state.linkRegister, 4)
    }

    func testInterpreterExecutesBranchToLinkRegister() throws {
        var memory = GuestMemory(size: 32)
        // bclr with BO=20 (ignore CR and CTR): common unconditional return form.
        try memory.writeUInt32((19 << 26) | (20 << 21) | (16 << 1), at: 0)

        var state = PowerPCState(programCounter: 0)
        state.linkRegister = 12
        var interpreter = PowerPCInterpreter()
        try interpreter.step(state: &state, memory: &memory)

        XCTAssertEqual(state.programCounter, 12)
        XCTAssertEqual(state.linkRegister, 12)
    }

    func testInterpreterExecutesUnconditionalConditionalBranchForm() throws {
        var memory = GuestMemory(size: 32)
        // bc BO=20, BI=0, BD=8: unconditional branch to PC+8.
        try memory.writeUInt32((16 << 26) | (20 << 21) | 8, at: 0)

        var state = PowerPCState()
        var interpreter = PowerPCInterpreter()
        try interpreter.step(state: &state, memory: &memory)

        XCTAssertEqual(state.programCounter, 8)
    }

    func testInterpreterExecutesRegisterArithmetic() throws {
        var memory = GuestMemory(size: 32)
        try memory.writeUInt32((14 << 26) | (3 << 21) | 9, at: 0)
        try memory.writeUInt32((14 << 26) | (4 << 21) | 4, at: 4)
        // add r5, r3, r4
        try memory.writeUInt32((31 << 26) | (5 << 21) | (3 << 16) | (4 << 11) | (266 << 1), at: 8)
        // subf r6, r3, r4 (r4 - r3)
        try memory.writeUInt32((31 << 26) | (6 << 21) | (3 << 16) | (4 << 11) | (40 << 1), at: 12)
        // or r7, r3, r4
        try memory.writeUInt32((31 << 26) | (3 << 21) | (7 << 16) | (4 << 11) | (444 << 1), at: 16)

        var state = PowerPCState()
        var interpreter = PowerPCInterpreter()
        for _ in 0..<5 {
            try interpreter.step(state: &state, memory: &memory)
        }

        XCTAssertEqual(state[register: 5], 13)
        XCTAssertEqual(state[register: 6], UInt64.max - 4)
        XCTAssertEqual(state[register: 7], 13)
        XCTAssertEqual(state.programCounter, 20)
    }
}
