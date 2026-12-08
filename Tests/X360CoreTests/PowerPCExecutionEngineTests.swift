import XCTest
@testable import X360Core

final class PowerPCExecutionEngineTests: XCTestCase {
    func testRAZeroIsGPR0ForMulliAndAddicButZeroForAddi() throws {
        var memory = GuestMemory(size: 12)
        // mulli r3, r0, 2; addic r4, r0, 5; addi r5, r0, 9
        try memory.writeUInt32((7 << 26) | (3 << 21) | 2, at: 0)
        try memory.writeUInt32((12 << 26) | (4 << 21) | 5, at: 4)
        try memory.writeUInt32((14 << 26) | (5 << 21) | 9, at: 8)

        var state = PowerPCState()
        state[register: 0] = 7
        var interpreter = PowerPCInterpreter()

        try interpreter.step(state: &state, memory: &memory)
        try interpreter.step(state: &state, memory: &memory)
        try interpreter.step(state: &state, memory: &memory)

        XCTAssertEqual(state[register: 3], 14)
        XCTAssertEqual(state[register: 4], 12)
        XCTAssertEqual(state[register: 5], 9)
        XCTAssertEqual(state.programCounter, 12)
    }

    func testExecutionEngineRunsOnlyWithinInstructionBudget() throws {
        var memory = GuestMemory(size: 16)
        // addi r3, r0, 7; addi r4, r3, 5
        try memory.writeUInt32((14 << 26) | (3 << 21) | 7, at: 0)
        try memory.writeUInt32((14 << 26) | (4 << 21) | (3 << 16) | 5, at: 4)
        var state = PowerPCState()
        var engine = PowerPCExecutionEngine()

        let result = engine.run(state: &state, memory: &memory, instructionBudget: 2)

        XCTAssertEqual(result.instructionsExecuted, 2)
        XCTAssertEqual(result.stopReason, .instructionBudgetReached)
        XCTAssertEqual(state[register: 3], 7)
        XCTAssertEqual(state[register: 4], 12)
        XCTAssertEqual(state.programCounter, 8)
    }

    func testExecutionEngineReportsUnsupportedInstructionWithoutAdvancingPC() throws {
        var memory = GuestMemory(size: 8)
        try memory.writeUInt32(0, at: 0)
        var state = PowerPCState()
        var engine = PowerPCExecutionEngine()

        let result = engine.run(state: &state, memory: &memory, instructionBudget: 10)

        XCTAssertEqual(result.instructionsExecuted, 0)
        XCTAssertEqual(result.stopReason, .unsupportedInstruction(0))
        XCTAssertEqual(state.programCounter, 0)
    }

    func testExecutionEngineTreatsZeroBudgetAsNoOp() {
        var memory = GuestMemory(size: 8)
        var state = PowerPCState()
        var engine = PowerPCExecutionEngine()

        let result = engine.run(state: &state, memory: &memory, instructionBudget: 0)

        XCTAssertEqual(result.instructionsExecuted, 0)
        XCTAssertEqual(result.stopReason, .instructionBudgetReached)
        XCTAssertEqual(state.programCounter, 0)
    }
}
