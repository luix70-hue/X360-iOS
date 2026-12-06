/// Stable identity for one of Xenon's six hardware-thread contexts.
///
/// Xenon has three CPU cores with two hardware threads per core. This type
/// describes the topology only; it does not schedule or execute threads.
public enum XenonThreadID: Int, CaseIterable, Equatable, Hashable {
    case core0Thread0 = 0
    case core0Thread1 = 1
    case core1Thread0 = 2
    case core1Thread1 = 3
    case core2Thread0 = 4
    case core2Thread1 = 5

    public var coreIndex: Int {
        rawValue / XenonProcessor.hardwareThreadsPerCore
    }

    public var hardwareThreadIndex: Int {
        rawValue % XenonProcessor.hardwareThreadsPerCore
    }
}

/// Initial state container for the Xenon CPU's six hardware-thread contexts.
///
/// This is topology scaffolding, not a functional parallel CPU scheduler.
/// Each context currently owns an independent starter PowerPC state.
public struct XenonProcessor: Equatable {
    public static let coreCount = 3
    public static let hardwareThreadsPerCore = 2
    public static let hardwareThreadCount = coreCount * hardwareThreadsPerCore

    private var threadStates: [PowerPCState]

    public init() {
        threadStates = Array(repeating: PowerPCState(), count: Self.hardwareThreadCount)
    }

    /// Accesses the architectural state associated with a stable thread ID.
    public subscript(thread id: XenonThreadID) -> PowerPCState {
        get { threadStates[id.rawValue] }
        set { threadStates[id.rawValue] = newValue }
    }
}
