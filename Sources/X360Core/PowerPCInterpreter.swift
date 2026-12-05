/// A deliberately small interpreter for a starter subset of PowerPC instructions.
/// This is not a complete Xenon CPU implementation.
public enum PowerPCInterpreterError: Error, Equatable {
    case unsupportedInstruction(UInt32)
    case effectiveAddressOutOfRange(UInt64)
}

public struct PowerPCInterpreter {
    public init() {}

    /// Executes one 32-bit big-endian instruction at the current program counter.
    /// The program counter advances only after the instruction completes successfully.
    public mutating func step(
        state: inout PowerPCState,
        memory: inout GuestMemory
    ) throws {
        guard let instructionAddress = Int(exactly: state.programCounter) else {
            throw PowerPCInterpreterError.effectiveAddressOutOfRange(state.programCounter)
        }

        let instruction = try memory.readUInt32(at: instructionAddress)
        let opcode = instruction >> 26
        let firstRegister = Int((instruction >> 21) & 0x1F)
        let secondRegister = Int((instruction >> 16) & 0x1F)
        let immediate = Int16(bitPattern: UInt16(truncatingIfNeeded: instruction))

        switch opcode {
        case 14:
            let base = secondRegister == 0 ? 0 : state[register: secondRegister]
            state[register: firstRegister] = base &+ UInt64(bitPattern: Int64(immediate))

        case 15:
            let base = secondRegister == 0 ? 0 : state[register: secondRegister]
            let shiftedImmediate = Int64(immediate) * 65_536
            state[register: firstRegister] = base &+ UInt64(bitPattern: shiftedImmediate)

        case 24:
            let unsignedImmediate = UInt64(instruction & 0xFFFF)
            state[register: secondRegister] = state[register: firstRegister] | unsignedImmediate

        case 32:
            let base = secondRegister == 0 ? 0 : state[register: secondRegister]
            let effectiveAddress = base &+ UInt64(bitPattern: Int64(immediate))
            guard let address = Int(exactly: effectiveAddress) else {
                throw PowerPCInterpreterError.effectiveAddressOutOfRange(effectiveAddress)
            }
            state[register: firstRegister] = UInt64(try memory.readUInt32(at: address))

        case 36:
            let base = secondRegister == 0 ? 0 : state[register: secondRegister]
            let effectiveAddress = base &+ UInt64(bitPattern: Int64(immediate))
            guard let address = Int(exactly: effectiveAddress) else {
                throw PowerPCInterpreterError.effectiveAddressOutOfRange(effectiveAddress)
            }
            try memory.writeUInt32(
                UInt32(truncatingIfNeeded: state[register: firstRegister]),
                at: address
            )

        case 31:
            let thirdRegister = Int((instruction >> 11) & 0x1F)
            let extendedOpcode = (instruction >> 1) & 0x3FF

            switch extendedOpcode {
            case 266: // add RT, RA, RB
                state[register: firstRegister] =
                    state[register: secondRegister] &+ state[register: thirdRegister]

            case 40: // subf RT, RA, RB = RB - RA
                state[register: firstRegister] =
                    state[register: thirdRegister] &- state[register: secondRegister]

            case 444: // or RA, RS, RB
                state[register: secondRegister] =
                    state[register: firstRegister] | state[register: thirdRegister]

            default:
                throw PowerPCInterpreterError.unsupportedInstruction(instruction)
            }

        default:
            throw PowerPCInterpreterError.unsupportedInstruction(instruction)
        }

        state.programCounter &+= 4
    }
}
