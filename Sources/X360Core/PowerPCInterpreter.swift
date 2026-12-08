/// A deliberately small interpreter for a starter subset of PowerPC instructions.
/// This is not a complete Xenon CPU implementation.
public enum PowerPCInterpreterError: Error, Equatable {
    case unsupportedInstruction(UInt32)
    case effectiveAddressOutOfRange(UInt64)
}

public struct PowerPCInterpreter {
    public init() {}

    /// Executes one 32-bit big-endian instruction at the current program counter.
    /// The PC changes only after the instruction completes successfully.
    public mutating func step(
        state: inout PowerPCState,
        memory: inout GuestMemory
    ) throws {
        guard let instructionAddress = Int(exactly: state.programCounter) else {
            throw PowerPCInterpreterError.effectiveAddressOutOfRange(state.programCounter)
        }

        let instruction = try memory.readUInt32(at: instructionAddress)
        let opcode = instruction >> 26
        let rt = Int((instruction >> 21) & 0x1F)
        let ra = Int((instruction >> 16) & 0x1F)
        let rb = Int((instruction >> 11) & 0x1F)
        let immediate = Int16(bitPattern: UInt16(truncatingIfNeeded: instruction))
        let currentPC = state.programCounter
        var nextPC = currentPC &+ 4

        func baseRegister(_ index: Int) -> UInt64 {
            index == 0 ? 0 : state[register: index]
        }

        func effectiveAddress(base: UInt64, displacement: Int16) -> UInt64 {
            base &+ UInt64(bitPattern: Int64(displacement))
        }

        func updateConditionField(_ field: Int, relation: UInt32) {
            let shift = 28 - (field * 4)
            let summaryOverflow: UInt32 = (state.exceptionRegister & 0x8000_0000) != 0 ? 1 : 0
            let fieldValue = (relation | summaryOverflow) << shift
            let mask = ~(UInt32(0xF) << shift)
            state.conditionRegister = (state.conditionRegister & mask) | fieldValue
        }

        switch opcode {
        case 10, 11: // cmpli / cmpi (immediate compare)
            let field = Int((instruction >> 23) & 0x7)
            let is64Bit = (instruction & (1 << 21)) != 0
            let lhs = state[register: ra]
            let relation: UInt32
            if opcode == 11 {
                let rhs = Int64(immediate)
                let lhsValue = is64Bit ? Int64(bitPattern: lhs) : Int64(Int32(truncatingIfNeeded: lhs))
                relation = lhsValue < rhs ? 0x8 : (lhsValue > rhs ? 0x4 : 0x2)
            } else {
                let rhs = UInt64(UInt16(truncatingIfNeeded: instruction))
                let lhsValue = is64Bit ? lhs : UInt64(UInt32(truncatingIfNeeded: lhs))
                relation = lhsValue < rhs ? 0x8 : (lhsValue > rhs ? 0x4 : 0x2)
            }
            updateConditionField(field, relation: relation)

        case 7: // mulli RT, RA, SIMM (low 64-bit result; RA=0 names GPR0)
            let product = Int64(bitPattern: state[register: ra]) &* Int64(immediate)
            state[register: rt] = UInt64(bitPattern: product)

        case 12, 13: // addic / addic. RT, RA, SIMM (RA=0 names GPR0)
            let addend = UInt64(bitPattern: Int64(immediate))
            let (result, overflow) = state[register: ra].addingReportingOverflow(addend)
            state[register: rt] = result
            state.carry = overflow

            if opcode == 13 {
                let signedResult = Int64(bitPattern: result)
                var cr0: UInt32 = signedResult < 0 ? 0x8000_0000 : (result == 0 ? 0x2000_0000 : 0x4000_0000)
                if (state.exceptionRegister & 0x8000_0000) != 0 {
                    cr0 |= 0x1000_0000
                }
                state.conditionRegister = (state.conditionRegister & 0x0FFF_FFFF) | cr0
            }

        case 14: // addi RT, RA, SIMM
            state[register: rt] = baseRegister(ra) &+ UInt64(bitPattern: Int64(immediate))

        case 15: // addis RT, RA, SIMM
            let shifted = Int64(immediate) << 16
            state[register: rt] = baseRegister(ra) &+ UInt64(bitPattern: shifted)

        case 16: // bc BO, BI, BD (basic CR-controlled branch subset)
            let bo = Int((instruction >> 21) & 0x1F)
            let bi = Int((instruction >> 16) & 0x1F)
            let displacement = Int16(bitPattern: UInt16(instruction & 0xFFFC))
            let ignoreCondition = (bo & 0x10) != 0
            let expectedCondition = (bo & 0x08) != 0
            let conditionBit = ((state.conditionRegister >> (31 - bi)) & 1) != 0
            let conditionOK = ignoreCondition || conditionBit == expectedCondition

            // BO[2] selects whether CTR is tested. When tested, CTR is
            // decremented first and BO[3] selects zero versus non-zero.
            let ignoreCount = (bo & 0x04) != 0
            let countOK: Bool
            if ignoreCount {
                countOK = true
            } else {
                state.countRegister = state.countRegister &- 1
                let countIsNonZero = state.countRegister != 0
                let branchOnZero = (bo & 0x02) != 0
                countOK = countIsNonZero != branchOnZero
            }
            if conditionOK && countOK {
                let target = UInt64(bitPattern: Int64(displacement))
                nextPC = (instruction & 0x2) != 0
                    ? target
                    : currentPC &+ target
            }
            if (instruction & 1) != 0 {
                state.linkRegister = currentPC &+ 4
            }

        case 18: // b / bl
            let encodedDisplacement = Int32(bitPattern: instruction & 0x03FF_FFFC)
            let displacement = (encodedDisplacement & 0x0200_0000) != 0
                ? encodedDisplacement | Int32(bitPattern: 0xFC00_0000)
                : encodedDisplacement
            let target = UInt64(bitPattern: Int64(displacement))
            nextPC = (instruction & 0x2) != 0 ? target : currentPC &+ target
            if (instruction & 1) != 0 {
                state.linkRegister = currentPC &+ 4
            }

        case 24: // ori RA, RS, UIMM
            state[register: ra] = state[register: rt] | UInt64(instruction & 0xFFFF)

        case 25: // oris RA, RS, UIMM
            state[register: ra] = state[register: rt] | (UInt64(instruction & 0xFFFF) << 16)

        case 26: // xori RA, RS, UIMM
            state[register: ra] = state[register: rt] ^ UInt64(instruction & 0xFFFF)

        case 27: // xoris RA, RS, UIMM
            state[register: ra] = state[register: rt] ^ (UInt64(instruction & 0xFFFF) << 16)

        case 28: // andi. RA, RS, UIMM; update CR0
            let result = state[register: rt] & UInt64(instruction & 0xFFFF)
            state[register: ra] = result
            let signedResult = Int64(bitPattern: result)
            var cr0: UInt32 = signedResult < 0 ? 0x8000_0000 : (result == 0 ? 0x2000_0000 : 0x4000_0000)
            if (state.exceptionRegister & 0x8000_0000) != 0 {
                cr0 |= 0x1000_0000
            }
            state.conditionRegister = (state.conditionRegister & 0x0FFF_FFFF) | cr0

        case 29: // andis. RA, RS, UIMM
            let result = state[register: rt] & (UInt64(instruction & 0xFFFF) << 16)
            state[register: ra] = result
            let signedResult = Int64(bitPattern: result)
            var cr0: UInt32 = signedResult < 0 ? 0x8000_0000 : (result == 0 ? 0x2000_0000 : 0x4000_0000)
            if (state.exceptionRegister & 0x8000_0000) != 0 {
                cr0 |= 0x1000_0000
            }
            state.conditionRegister = (state.conditionRegister & 0x0FFF_FFFF) | cr0

        case 32: // lwz RT, D(RA)
            let addressValue = effectiveAddress(base: baseRegister(ra), displacement: immediate)
            guard let address = Int(exactly: addressValue) else {
                throw PowerPCInterpreterError.effectiveAddressOutOfRange(addressValue)
            }
            state[register: rt] = UInt64(try memory.readUInt32(at: address))

        case 36: // stw RS, D(RA)
            let addressValue = effectiveAddress(base: baseRegister(ra), displacement: immediate)
            guard let address = Int(exactly: addressValue) else {
                throw PowerPCInterpreterError.effectiveAddressOutOfRange(addressValue)
            }
            try memory.writeUInt32(UInt32(truncatingIfNeeded: state[register: rt]), at: address)

        case 31:
            let extendedOpcode = (instruction >> 1) & 0x3FF
            switch extendedOpcode {
            case 0, 32: // cmp / cmpl (register compare)
                let field = Int((instruction >> 23) & 0x7)
                let is64Bit = (instruction & (1 << 21)) != 0
                let lhs = state[register: ra]
                let rhs = state[register: rb]
                let relation: UInt32
                if extendedOpcode == 0 {
                    let lhsValue = is64Bit ? Int64(bitPattern: lhs) : Int64(Int32(truncatingIfNeeded: lhs))
                    let rhsValue = is64Bit ? Int64(bitPattern: rhs) : Int64(Int32(truncatingIfNeeded: rhs))
                    relation = lhsValue < rhsValue ? 0x8 : (lhsValue > rhsValue ? 0x4 : 0x2)
                } else {
                    let lhsValue = is64Bit ? lhs : UInt64(UInt32(truncatingIfNeeded: lhs))
                    let rhsValue = is64Bit ? rhs : UInt64(UInt32(truncatingIfNeeded: rhs))
                    relation = lhsValue < rhsValue ? 0x8 : (lhsValue > rhsValue ? 0x4 : 0x2)
                }
                updateConditionField(field, relation: relation)

            case 10, 8: // addc / subfc
                let lhs = state[register: ra]
                let rhs = state[register: rb]
                let result: UInt64
                let carry: Bool
                if extendedOpcode == 10 {
                    let (sum, overflow) = lhs.addingReportingOverflow(rhs)
                    result = sum
                    carry = overflow
                } else {
                    result = rhs &- lhs
                    carry = rhs >= lhs
                }
                state[register: rt] = result
                state.carry = carry
                if (instruction & 1) != 0 {
                    let signedResult = Int64(bitPattern: result)
                    var cr0: UInt32 = signedResult < 0 ? 0x8000_0000 : (result == 0 ? 0x2000_0000 : 0x4000_0000)
                    if (state.exceptionRegister & 0x8000_0000) != 0 {
                        cr0 |= 0x1000_0000
                    }
                    state.conditionRegister = (state.conditionRegister & 0x0FFF_FFFF) | cr0
                }

            case 138, 136, 202, 200: // adde, subfe, addze, subfze
                let lhs = state[register: ra]
                let usesSecondOperand = extendedOpcode == 138 || extendedOpcode == 136
                let isSubtract = extendedOpcode == 136 || extendedOpcode == 200
                let rhs = usesSecondOperand ? state[register: rb] : 0
                let firstOperand = isSubtract ? ~lhs : lhs
                let carryIn: UInt64 = state.carry ? 1 : 0
                let (partial, overflow1) = rhs.addingReportingOverflow(firstOperand)
                let (result, overflow2) = partial.addingReportingOverflow(carryIn)
                state[register: rt] = result
                state.carry = overflow1 || overflow2
                if (instruction & 1) != 0 {
                    let signedResult = Int64(bitPattern: result)
                    var cr0: UInt32 = signedResult < 0 ? 0x8000_0000 : (result == 0 ? 0x2000_0000 : 0x4000_0000)
                    if (state.exceptionRegister & 0x8000_0000) != 0 {
                        cr0 |= 0x1000_0000
                    }
                    state.conditionRegister = (state.conditionRegister & 0x0FFF_FFFF) | cr0
                }

            case 266, 40: // add / subf (optional record bit)
                let result = extendedOpcode == 266
                    ? state[register: ra] &+ state[register: rb]
                    : state[register: rb] &- state[register: ra]
                state[register: rt] = result
                if (instruction & 1) != 0 {
                    let signedResult = Int64(bitPattern: result)
                    var cr0: UInt32 = signedResult < 0 ? 0x8000_0000 : (result == 0 ? 0x2000_0000 : 0x4000_0000)
                    if (state.exceptionRegister & 0x8000_0000) != 0 {
                        cr0 |= 0x1000_0000
                    }
                    state.conditionRegister = (state.conditionRegister & 0x0FFF_FFFF) | cr0
                }

            case 444: // or RA, RS, RB (optional record bit)
                let result = state[register: rt] | state[register: rb]
                state[register: ra] = result
                if (instruction & 1) != 0 {
                    let signedResult = Int64(bitPattern: result)
                    var cr0: UInt32 = signedResult < 0 ? 0x8000_0000 : (result == 0 ? 0x2000_0000 : 0x4000_0000)
                    if (state.exceptionRegister & 0x8000_0000) != 0 {
                        cr0 |= 0x1000_0000
                    }
                    state.conditionRegister = (state.conditionRegister & 0x0FFF_FFFF) | cr0
                }

            case 316, 28, 124, 284: // xor, and, nor, eqv
                let lhs = state[register: rt]
                let rhs = state[register: rb]
                let result: UInt64
                switch extendedOpcode {
                case 316: result = lhs ^ rhs
                case 28: result = lhs & rhs
                case 124: result = ~(lhs | rhs)
                default: result = ~(lhs ^ rhs) // eqv
                }
                state[register: ra] = result
                if (instruction & 1) != 0 {
                    let signedResult = Int64(bitPattern: result)
                    var cr0: UInt32 = signedResult < 0 ? 0x8000_0000 : (result == 0 ? 0x2000_0000 : 0x4000_0000)
                    if (state.exceptionRegister & 0x8000_0000) != 0 {
                        cr0 |= 0x1000_0000
                    }
                    state.conditionRegister = (state.conditionRegister & 0x0FFF_FFFF) | cr0
                }

            case 339: // mfspr RT, SPR (support LR and CTR)
                let spr = Int(((instruction >> 16) & 0x1F) << 5 | ((instruction >> 11) & 0x1F))
                switch spr {
                case 8: state[register: rt] = state.linkRegister
                case 9: state[register: rt] = state.countRegister
                default: throw PowerPCInterpreterError.unsupportedInstruction(instruction)
                }

            case 467: // mtspr SPR, RS (support LR and CTR)
                let spr = Int(((instruction >> 16) & 0x1F) << 5 | ((instruction >> 11) & 0x1F))
                switch spr {
                case 8: state.linkRegister = state[register: rt]
                case 9: state.countRegister = state[register: rt]
                default: throw PowerPCInterpreterError.unsupportedInstruction(instruction)
                }

            default:
                throw PowerPCInterpreterError.unsupportedInstruction(instruction)
            }

        case 19: // bclr (common blr form)
            let extendedOpcode = (instruction >> 1) & 0x3FF
            guard extendedOpcode == 16 else {
                throw PowerPCInterpreterError.unsupportedInstruction(instruction)
            }
            let bo = Int((instruction >> 21) & 0x1F)
            let bi = Int((instruction >> 16) & 0x1F)
            let ignoreCondition = (bo & 0x10) != 0
            let expectedCondition = (bo & 0x08) != 0
            let conditionBit = ((state.conditionRegister >> (31 - bi)) & 1) != 0
            let conditionOK = ignoreCondition || conditionBit == expectedCondition

            let ignoreCount = (bo & 0x04) != 0
            let countOK: Bool
            if ignoreCount {
                countOK = true
            } else {
                state.countRegister = state.countRegister &- 1
                let countIsNonZero = state.countRegister != 0
                let branchOnZero = (bo & 0x02) != 0
                countOK = countIsNonZero != branchOnZero
            }

            // Capture the old LR before applying LK.
            let returnAddress = state.linkRegister & ~UInt64(3)
            if conditionOK && countOK {
                nextPC = returnAddress
            }
            if (instruction & 1) != 0 {
                state.linkRegister = currentPC &+ 4
            }

        default:
            throw PowerPCInterpreterError.unsupportedInstruction(instruction)
        }

        state.programCounter = nextPC
    }
}
