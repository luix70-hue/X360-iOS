import XCTest
@testable import X360Core

final class PowerPCExecutionEngineTests: XCTestCase {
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
