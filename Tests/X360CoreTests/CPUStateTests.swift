import XCTest
@testable import X360Core

final class CPUStateTests: XCTestCase {
    func testInitialStateHas32ZeroedRegisters() {
        let cpu = CPUState()
        XCTAssertEqual(cpu.gpr.count, 32)
        XCTAssertTrue(cpu.gpr.allSatisfy { $0 == 0 })
        XCTAssertEqual(cpu.instructionPointer, 0)
    }

    func testRegisterReadAndWrite() {
        var cpu = CPUState()
        XCTAssertTrue(cpu.writeGPR(7, value: 0x1234))
        XCTAssertEqual(cpu.readGPR(7), 0x1234)
    }

    func testInvalidRegisterIndexesAreRejected() {
        var cpu = CPUState()
        XCTAssertNil(cpu.readGPR(32))
        XCTAssertFalse(cpu.writeGPR(-1, value: 1))
    }

    func testResetClearsState() {
        var cpu = CPUState(instructionPointer: 0x1000, linkRegister: 0x2000)
        _ = cpu.writeGPR(1, value: 99)
        cpu.reset()
        XCTAssertEqual(cpu.instructionPointer, 0)
        XCTAssertEqual(cpu.linkRegister, 0)
        XCTAssertEqual(cpu.readGPR(1), 0)
    }
}
