/// Small, bounds-checked byte address space for early emulator tests.
///
/// This is not the Xbox 360 memory map. Real hardware memory regions,
/// address translation, caching, and memory-mapped devices are future work.
public struct AddressSpace {
    private var storage: [UInt8]

    public var size: Int { storage.count }

    public init(size: Int) {
        precondition(size >= 0, "Memory size cannot be negative")
        storage = Array(repeating: 0, count: size)
    }

    public func readByte(at address: UInt64) -> UInt8? {
        guard let index = validIndex(address) else { return nil }
        return storage[index]
    }

    @discardableResult
    public mutating func writeByte(_ value: UInt8, at address: UInt64) -> Bool {
        guard let index = validIndex(address) else { return false }
        storage[index] = value
        return true
    }

    private func validIndex(_ address: UInt64) -> Int? {
        guard address < UInt64(storage.count) else { return nil }
        return Int(address)
    }
}
