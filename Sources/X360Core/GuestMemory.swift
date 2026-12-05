import Foundation

public enum GuestMemoryError: Error, Equatable {
    case addressOutOfBounds(address: Int, byteCount: Int)
}

/// Simple byte-addressable guest memory.
///
/// PowerPC systems are big-endian by default for the data model used here.
/// This class is intentionally small; memory mapping and device regions are
/// future work.
public struct GuestMemory {
    public private(set) var bytes: [UInt8]

    public init(size: Int) {
        precondition(size >= 0)
        bytes = Array(repeating: 0, count: size)
    }

    public var size: Int { bytes.count }

    public mutating func readByte(at address: Int) throws -> UInt8 {
        try validate(address: address, byteCount: 1)
        return bytes[address]
    }

    public mutating func writeByte(_ value: UInt8, at address: Int) throws {
        try validate(address: address, byteCount: 1)
        bytes[address] = value
    }

    public func readUInt32(at address: Int) throws -> UInt32 {
        try validate(address: address, byteCount: 4)
        return bytes[address..<(address + 4)].reduce(UInt32(0)) {
            ($0 << 8) | UInt32($1)
        }
    }

    public mutating func writeUInt32(_ value: UInt32, at address: Int) throws {
        try validate(address: address, byteCount: 4)
        for index in 0..<4 {
            let shift = (3 - index) * 8
            bytes[address + index] = UInt8((value >> shift) & 0xFF)
        }
    }

    private func validate(address: Int, byteCount: Int) throws {
        guard address >= 0,
              byteCount >= 0,
              address <= bytes.count,
              byteCount <= bytes.count - address else {
            throw GuestMemoryError.addressOutOfBounds(
                address: address,
                byteCount: byteCount
            )
        }
    }
}
