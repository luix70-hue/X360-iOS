/// Architectural state container for one Xbox 360 Xenon hardware thread.
///
/// This is a data model only: it does not execute PowerPC instructions yet.
/// The Xbox 360 Xenon CPU has three cores with two hardware threads per core;
/// execution and thread scheduling will be implemented in later milestones.
public struct CPUState {
    public static let generalPurposeRegisterCount = 32

    /// 32 64-bit general-purpose registers.
    public var gpr: [UInt64]
    /// Instruction address of the next instruction to be handled.
    public var instructionPointer: UInt64
    public var linkRegister: UInt64
    public var countRegister: UInt64
    /// Condition register (32 bits).
    public var conditionRegister: UInt32
    /// Machine state register (64 bits).
    public var machineStateRegister: UInt64

    public init(
        instructionPointer: UInt64 = 0,
        linkRegister: UInt64 = 0,
        countRegister: UInt64 = 0,
        conditionRegister: UInt32 = 0,
        machineStateRegister: UInt64 = 0
    ) {
        self.gpr = Array(repeating: 0, count: Self.generalPurposeRegisterCount)
        self.instructionPointer = instructionPointer
        self.linkRegister = linkRegister
        self.countRegister = countRegister
        self.conditionRegister = conditionRegister
        self.machineStateRegister = machineStateRegister
    }

    /// Reads a general-purpose register. Invalid indexes return nil.
    public func readGPR(_ index: Int) -> UInt64? {
        guard gpr.indices.contains(index) else { return nil }
        return gpr[index]
    }

    /// Writes a general-purpose register. Invalid indexes return false.
    @discardableResult
    public mutating func writeGPR(_ index: Int, value: UInt64) -> Bool {
        guard gpr.indices.contains(index) else { return false }
        gpr[index] = value
        return true
    }

    /// Resets the modeled architectural state to its initial values.
    public mutating func reset() {
        gpr = Array(repeating: 0, count: Self.generalPurposeRegisterCount)
        instructionPointer = 0
        linkRegister = 0
        countRegister = 0
        conditionRegister = 0
        machineStateRegister = 0
    }
}
