public enum PowerPCExecutionStopReason: Equatable {
    case instructionBudgetReached
    case unsupportedInstruction(UInt32)
    case memoryFault
    case effectiveAddressOutOfRange(UInt64)
}

public struct PowerPCExecutionResult: Equatable {
    public let instructionsExecuted: Int
    public let stopReason: PowerPCExecutionStopReason
}

/// Bounded execution driver for the currently implemented PowerPC subset.
/// It is a development harness, not a Xenon scheduler or a game runtime.
public struct PowerPCExecutionEngine {
    private var interpreter = PowerPCInterpreter()

    public init() {}

    public mutating func run(
        state: inout PowerPCState,
        memory: inout GuestMemory,
        instructionBudget: Int
    ) -> PowerPCExecutionResult {
        let budget = max(0, instructionBudget)
        var executed = 0

        while executed < budget {
            do {
                try interpreter.step(state: &state, memory: &memory)
                executed += 1
            } catch let error as PowerPCInterpreterError {
                switch error {
                case .unsupportedInstruction(let word):
                    return PowerPCExecutionResult(
                        instructionsExecuted: executed,
                        stopReason: .unsupportedInstruction(word)
                    )
                case .effectiveAddressOutOfRange(let address):
                    return PowerPCExecutionResult(
                        instructionsExecuted: executed,
                        stopReason: .effectiveAddressOutOfRange(address)
                    )
                }
            } catch {
                return PowerPCExecutionResult(
                    instructionsExecuted: executed,
                    stopReason: .memoryFault
                )
            }
        }

        return PowerPCExecutionResult(
            instructionsExecuted: executed,
            stopReason: .instructionBudgetReached
        )
    }
}
