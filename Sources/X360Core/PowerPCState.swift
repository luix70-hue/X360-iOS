/// Architectural state for an experimental 64-bit PowerPC guest CPU.
///
/// This is a starting data model only. It does not yet execute Xbox 360
/// instructions or model the console's complete multi-core Xenon processor.
public struct PowerPCState: Equatable {
    public static let generalPurposeRegisterCount = 32

    /// General-purpose registers (GPR0...GPR31).
    public var gpr: [UInt64]

    /// Instruction address of the next guest instruction.
    public var programCounter: UInt64

    /// Link register.
    public var linkRegister: UInt64

    /// Count register.
    public var countRegister: UInt64

    /// Condition register.
    public var conditionRegister: UInt32

    /// Fixed-point exception register (initial model).
    public var exceptionRegister: UInt32

    public init(
        programCounter: UInt64 = 0,
        gpr: [UInt64] = Array(
            repeating: 0,
            count: PowerPCState.generalPurposeRegisterCount
        )
    ) {
        precondition(gpr.count == Self.generalPurposeRegisterCount)
        self.gpr = gpr
        self.programCounter = programCounter
        self.linkRegister = 0
        self.countRegister = 0
        self.conditionRegister = 0
        self.exceptionRegister = 0
    }

    /// XER carry bit (CA), stored at architectural bit 29.
    public var carry: Bool {
        get { (exceptionRegister & 0x2000_0000) != 0 }
        set {
            if newValue {
                exceptionRegister |= 0x2000_0000
            } else {
                exceptionRegister &= ~0x2000_0000
            }
        }
    }

    public subscript(register index: Int) -> UInt64 {
        get {
            precondition((0..<Self.generalPurposeRegisterCount).contains(index))
            return gpr[index]
        }
        set {
            precondition((0..<Self.generalPurposeRegisterCount).contains(index))
            gpr[index] = newValue
        }
    }
}
