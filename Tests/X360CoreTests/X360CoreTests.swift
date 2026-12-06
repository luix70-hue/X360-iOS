import XCTest
@testable import X360Core

final class X360CoreTests: XCTestCase {
    func testInterpreterExecutesSignedAndUnsignedCompareInstructions() throws {
        var memory = GuestMemory(size: 32)
        // cmpi cr2, 1, r3, -1 (signed 64-bit): r3 is less than -1.
        try memory.writeUInt32((11 << 26) | (2 << 23) | (1 << 21) | (3 << 16) | 0xFFFF, at: 0)
        // cmpl cr3, 1, r4, 1 (unsigned 64-bit): r4 is greater than 1.
        try memory.writeUInt32((10 << 26) | (3 << 23) | (1 << 21) | (4 << 16) | 1, at: 4)
        // cmp cr1, 1, r5, r6 (signed 64-bit): equal.
        try memory.writeUInt32((31 << 26) | (1 << 23) | (1 << 21) | (5 << 16) | (6 << 11), at: 8)
        // cmpl cr4, 1, r7, r8 (unsigned 64-bit): r7 is less.
        try memory.writeUInt32((31 << 26) | (4 << 23) | (1 << 21) | (7 << 16) | (8 << 11) | (32 << 1), at: 12)

        var state = PowerPCState()
        state[register: 3] = UInt64(bitPattern: -5)
        state[register: 4] = UInt64.max
        state[register: 5] = 42
        state[register: 6] = 42
        state[register: 7] = 1
        state[register: 8] = 2
        state.exceptionRegister = 0x8000_0000
        var interpreter = PowerPCInterpreter()

        for _ in 0..<4 {
            try interpreter.step(state: &state, memory: &memory)
        }

        XCTAssertEqual((state.conditionRegister >> 20) & 0xF, 0x9) // CR2: LT + SO
        XCTAssertEqual((state.conditionRegister >> 16) & 0xF, 0x5) // CR3: GT + SO
        XCTAssertEqual((state.conditionRegister >> 24) & 0xF, 0x3) // CR1: EQ + SO
        XCTAssertEqual((state.conditionRegister >> 12) & 0xF, 0x9) // CR4: LT + SO
        XCTAssertEqual(state.programCounter, 16)
    }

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
    func testInterpreterExecutesImmediateArithmeticAndLogicalInstructions() throws {
        var memory = GuestMemory(size: 64)
        // addi r3, r0, 0x1234
        try memory.writeUInt32((14 << 26) | (3 << 21) | 0x1234, at: 0)
        // mulli r4, r3, -2
        try memory.writeUInt32((7 << 26) | (4 << 21) | (3 << 16) | 0xFFFE, at: 4)
        // oris r5, r3, 1
        try memory.writeUInt32((25 << 26) | (3 << 21) | (5 << 16) | 1, at: 8)
        // xori r6, r5, 0x34
        try memory.writeUInt32((26 << 26) | (5 << 21) | (6 << 16) | 0x34, at: 12)
        // andi. r7, r6, 0xFF
        try memory.writeUInt32((28 << 26) | (6 << 21) | (7 << 16) | 0xFF, at: 16)
        // addic r8, r7, -1
        try memory.writeUInt32((12 << 26) | (8 << 21) | (7 << 16) | 0xFFFF, at: 20)
        // addic. r9, r7, 5
        try memory.writeUInt32((13 << 26) | (9 << 21) | (7 << 16) | 5, at: 24)

        var state = PowerPCState()
        var interpreter = PowerPCInterpreter()
        for _ in 0..<7 {
            try interpreter.step(state: &state, memory: &memory)
        }

        XCTAssertEqual(state[register: 4], UInt64.max - 0x2467)
        XCTAssertEqual(state[register: 5], 0x1_1234)
        XCTAssertEqual(state[register: 6], 0x1_1200)
        XCTAssertEqual(state[register: 7], 0)
        XCTAssertEqual(state[register: 8], UInt64.max)
        XCTAssertEqual(state[register: 9], 5)
        XCTAssertEqual(state.conditionRegister >> 28, 0x4)
        XCTAssertEqual(state.programCounter, 28)
    }

    func testAddcAndSubfcUpdateXERCarry() throws {
        var memory = GuestMemory(size: 16)
        // addc r5, r3, r4; subfc r6, r3, r4
        try memory.writeUInt32((31 << 26) | (5 << 21) | (3 << 16) | (4 << 11) | (10 << 1), at: 0)
        try memory.writeUInt32((31 << 26) | (6 << 21) | (3 << 16) | (4 << 11) | (8 << 1), at: 4)

        var state = PowerPCState()
        state[register: 3] = UInt64.max
        state[register: 4] = 1
        var interpreter = PowerPCInterpreter()
        try interpreter.step(state: &state, memory: &memory)

        XCTAssertEqual(state[register: 5], 0)
        XCTAssertTrue(state.carry)

        state[register: 3] = 2
        state[register: 4] = 5
        try interpreter.step(state: &state, memory: &memory)
        XCTAssertEqual(state[register: 6], 3)
        XCTAssertTrue(state.carry) // RB >= RA means no unsigned borrow
        XCTAssertEqual(state.programCounter, 8)
    }

    func testRegisterLogicalOperationsAndRecordBit() throws {
        var memory = GuestMemory(size: 32)
        // xor r5, r3, r4; and. r6, r3, r4; nor r7, r3, r4; eqv r8, r3, r4
        try memory.writeUInt32((31 << 26) | (3 << 21) | (5 << 16) | (4 << 11) | (316 << 1), at: 0)
        try memory.writeUInt32((31 << 26) | (3 << 21) | (6 << 16) | (4 << 11) | (28 << 1) | 1, at: 4)
        try memory.writeUInt32((31 << 26) | (3 << 21) | (7 << 16) | (4 << 11) | (124 << 1), at: 8)
        try memory.writeUInt32((31 << 26) | (3 << 21) | (8 << 16) | (4 << 11) | (284 << 1), at: 12)

        var state = PowerPCState()
        state[register: 3] = 0xF0
        state[register: 4] = 0x0F
        state.exceptionRegister = 0x8000_0000
        var interpreter = PowerPCInterpreter()
        for _ in 0..<4 {
            try interpreter.step(state: &state, memory: &memory)
        }

        XCTAssertEqual(state[register: 5], 0xFF)
        XCTAssertEqual(state[register: 6], 0)
        XCTAssertEqual(state[register: 7], UInt64.max - 0xFF)
        XCTAssertEqual(state[register: 8], UInt64.max - 0xFF)
        XCTAssertEqual(state.conditionRegister >> 28, 0x3) // EQ + XER.SO
        XCTAssertEqual(state.programCounter, 16)
    }

    func testAddicUpdatesXERCarryAndAddicDotUpdatesCR0() throws {
        var memory = GuestMemory(size: 8)
        // addic. r4, r3, 1: 0xFFFF...FFFF + 1 = 0, with carry.
        try memory.writeUInt32((13 << 26) | (4 << 21) | (3 << 16) | 1, at: 0)

        var state = PowerPCState()
        state[register: 3] = UInt64.max
        state.exceptionRegister = 0x8000_0000 // XER.S
        var interpreter = PowerPCInterpreter()
        try interpreter.step(state: &state, memory: &memory)

        XCTAssertEqual(state[register: 4], 0)
        XCTAssertTrue(state.carry)
        XCTAssertEqual(state.conditionRegister >> 28, 0x3) // EQ + SO
        XCTAssertEqual(state.programCounter, 4)
    }

    func testAddicClearsXERCarryWhenThereIsNoUnsignedCarry() throws {
        var memory = GuestMemory(size: 8)
        // addic r4, r3, 1
        try memory.writeUInt32((12 << 26) | (4 << 21) | (3 << 16) | 1, at: 0)

        var state = PowerPCState()
        state[register: 3] = 5
        state.carry = true
        var interpreter = PowerPCInterpreter()
        try interpreter.step(state: &state, memory: &memory)

        XCTAssertEqual(state[register: 4], 6)
        XCTAssertFalse(state.carry)
    }


    func testCarryInArithmeticInstructions() throws {
        var memory = GuestMemory(size: 32)
        // adde r6, r3, r4; subfe r7, r3, r4; addze r8, r3; subfze r9, r3
        try memory.writeUInt32((31 << 26) | (6 << 21) | (3 << 16) | (4 << 11) | (138 << 1), at: 0)
        try memory.writeUInt32((31 << 26) | (7 << 21) | (3 << 16) | (4 << 11) | (136 << 1), at: 4)
        try memory.writeUInt32((31 << 26) | (8 << 21) | (3 << 16) | (202 << 1), at: 8)
        try memory.writeUInt32((31 << 26) | (9 << 21) | (3 << 16) | (200 << 1), at: 12)

        var state = PowerPCState()
        state[register: 3] = 2
        state[register: 4] = 5
        state.carry = true
        var interpreter = PowerPCInterpreter()

        try interpreter.step(state: &state, memory: &memory)
        XCTAssertEqual(state[register: 6], 8) // 2 + 5 + CA
        XCTAssertFalse(state.carry)

        state.carry = true
        try interpreter.step(state: &state, memory: &memory)
        XCTAssertEqual(state[register: 7], 3) // 5 - 2 - (1 - CA)
        XCTAssertTrue(state.carry)

        state.carry = true
        try interpreter.step(state: &state, memory: &memory)
        XCTAssertEqual(state[register: 8], 3) // 2 + CA
        XCTAssertFalse(state.carry)

        state.carry = true
        try interpreter.step(state: &state, memory: &memory)
        XCTAssertEqual(state[register: 9], UInt64.max - 1) // 0 - 2 - (1 - CA)
        XCTAssertFalse(state.carry)
        XCTAssertEqual(state.programCounter, 16)
    }



    func testAddSubfAndOrRecordBitUpdatesCR0() throws {
        var memory = GuestMemory(size: 16)
        // add. r5,r3,r4; subf. r6,r3,r4; or. r7,r3,r4
        try memory.writeUInt32((31 << 26) | (5 << 21) | (3 << 16) | (4 << 11) | (266 << 1) | 1, at: 0)
        try memory.writeUInt32((31 << 26) | (6 << 21) | (3 << 16) | (4 << 11) | (40 << 1) | 1, at: 4)
        try memory.writeUInt32((31 << 26) | (3 << 21) | (7 << 16) | (4 << 11) | (444 << 1) | 1, at: 8)

        var state = PowerPCState()
        state[register: 3] = 2
        state[register: 4] = 5
        state.exceptionRegister = 0x8000_0000 // XER.SO
        var interpreter = PowerPCInterpreter()

        try interpreter.step(state: &state, memory: &memory)
        XCTAssertEqual(state[register: 5], 7)
        XCTAssertEqual(state.conditionRegister >> 28, 0x5) // GT + SO

        try interpreter.step(state: &state, memory: &memory)
        XCTAssertEqual(state[register: 6], 3)
        XCTAssertEqual(state.conditionRegister >> 28, 0x5) // GT + SO

        try interpreter.step(state: &state, memory: &memory)
        XCTAssertEqual(state[register: 7], 7)
        XCTAssertEqual(state.conditionRegister >> 28, 0x5) // GT + SO
    }


    func testXenonTopologyHasThreeCoresAndSixIndependentThreadStates() {
        var processor = XenonProcessor()

        XCTAssertEqual(XenonProcessor.coreCount, 3)
        XCTAssertEqual(XenonProcessor.hardwareThreadsPerCore, 2)
        XCTAssertEqual(XenonProcessor.hardwareThreadCount, 6)
        XCTAssertEqual(XenonThreadID.allCases.count, 6)

        for id in XenonThreadID.allCases {
            XCTAssertEqual(id.coreIndex, id.rawValue / 2)
            XCTAssertEqual(id.hardwareThreadIndex, id.rawValue % 2)
        }

        var first = processor[thread: .core0Thread0]
        first[register: 3] = 0x1234
        first.programCounter = 0x1000
        processor[thread: .core0Thread0] = first

        var second = processor[thread: .core0Thread1]
        second[register: 3] = 0x5678
        second.programCounter = 0x2000
        processor[thread: .core0Thread1] = second

        XCTAssertEqual(processor[thread: .core0Thread0][register: 3], 0x1234)
        XCTAssertEqual(processor[thread: .core0Thread0].programCounter, 0x1000)
        XCTAssertEqual(processor[thread: .core0Thread1][register: 3], 0x5678)
        XCTAssertEqual(processor[thread: .core0Thread1].programCounter, 0x2000)
        XCTAssertEqual(processor[thread: .core1Thread0], PowerPCState())
    }

    func testXbox360ContentDirectoryScannerRecognizesDLCAndTitleID() {
        let result = Xbox360ContentDirectoryScanner.inspect(path: "/Content/0000000000000000/415608C3/00000002")
        XCTAssertEqual(result?.kind, .downloadableContent)
        XCTAssertEqual(result?.titleID, "415608C3")
    }

    func testXbox360ContentDirectoryScannerRecognizesTitleUpdates() {
        let result = Xbox360ContentDirectoryScanner.inspect(path: "Content/0000000000000000/415608C3/000B0000")
        XCTAssertEqual(result?.kind, .titleUpdate)
        XCTAssertEqual(result?.titleID, "415608C3")
    }

    func testXbox360ContentDirectoryScannerRecognizesSavedGames() {
        let result = Xbox360ContentDirectoryScanner.inspect(path: "Content/0000000000000000/415608C3/00000001")
        XCTAssertEqual(result?.kind, .savedGame)
        XCTAssertEqual(result?.titleID, "415608C3")
    }

    func testXbox360ContentDirectoryScannerIgnoresUnrelatedPaths() {
        XCTAssertNil(Xbox360ContentDirectoryScanner.inspect(path: "Downloads/00000002/file.bin"))
    }


    func testGuestMemoryReadsAndWrites64BitBigEndianValues() throws {
        var memory = GuestMemory(size: 16)
        try memory.writeUInt64(0x0123_4567_89AB_CDEF, at: 4)
        XCTAssertEqual(try memory.readUInt64(at: 4), 0x0123_4567_89AB_CDEF)
        XCTAssertEqual(try memory.readBytes(at: 4, count: 8), [1, 35, 69, 103, 137, 171, 205, 239])
    }

    func testGuestMemoryCopiesByteRangesWithBoundsChecks() throws {
        var memory = GuestMemory(size: 8)
        try memory.writeBytes([0xAA, 0xBB, 0xCC], at: 2)
        XCTAssertEqual(try memory.readBytes(at: 2, count: 3), [0xAA, 0xBB, 0xCC])
        XCTAssertThrowsError(try memory.writeBytes([1, 2], at: 7))
        XCTAssertThrowsError(try memory.readBytes(at: -1, count: 1))
    }

    func testXEX2HeaderParsesFixedFieldsAndOptionalHeaders() throws {
        var bytes = Array(repeating: UInt8(0), count: 40)
        bytes.replaceSubrange(0..<4, with: Array("XEX2".utf8))
        func put(_ value: UInt32, at offset: Int) {
            for index in 0..<4 {
                bytes[offset + index] = UInt8((value >> ((3 - index) * 8)) & 0xFF)
            }
        }
        put(0x1234, at: 4)
        put(0x200, at: 8)
        put(0x80, at: 16)
        put(2, at: 20)
        put(0x0001_0100, at: 24)
        put(0x8200, at: 28)
        put(0x0001_0201, at: 32)
        put(0x8200_0000, at: 36)

        let header = try XEX2Header.parse(Data(bytes))
        XCTAssertEqual(header.moduleFlags, 0x1234)
        XCTAssertEqual(header.peDataOffset, 0x200)
        XCTAssertEqual(header.securityInfoOffset, 0x80)
        XCTAssertEqual(header.entryPoint, 0x8200)
        XCTAssertEqual(header.imageBaseAddress, 0x8200_0000)
    }

    func testXEX2HeaderRejectsInvalidMagicAndTruncatedTables() {
        XCTAssertThrowsError(try XEX2Header.parse(Data(repeating: 0, count: 24)))
        var bytes = Array(repeating: UInt8(0), count: 24)
        bytes.replaceSubrange(0..<4, with: Array("XEX2".utf8))
        bytes[23] = 1
        XCTAssertThrowsError(try XEX2Header.parse(Data(bytes)))
    }
}
