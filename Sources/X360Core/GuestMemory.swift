import Foundation

public enum GuestMemoryError: Error, Equatable {
    case addressOutOfBounds(address: Int, byteCount: Int)
}

/// Bounds-checked byte-addressable guest memory with big-endian accessors.
/// This flat buffer is not the Xbox 360 memory map.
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

    public func readBytes(at address: Int, count: Int) throws -> [UInt8] {
        try validate(address: address, byteCount: count)
        return Array(bytes[address..<(address + count)])
    }

    public mutating func writeBytes(_ data: [UInt8], at address: Int) throws {
        try validate(address: address, byteCount: data.count)
        guard !data.isEmpty else { return }
        bytes.replaceSubrange(address..<(address + data.count), with: data)
    }

    public func readUInt32(at address: Int) throws -> UInt32 {
        try validate(address: address, byteCount: 4)
        return bytes[address..<(address + 4)].reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
    }

    public mutating func writeUInt32(_ value: UInt32, at address: Int) throws {
        try validate(address: address, byteCount: 4)
        for index in 0..<4 {
            bytes[address + index] = UInt8((value >> ((3 - index) * 8)) & 0xFF)
        }
    }

    public func readUInt64(at address: Int) throws -> UInt64 {
        try validate(address: address, byteCount: 8)
        return bytes[address..<(address + 8)].reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }
    }

    public mutating func writeUInt64(_ value: UInt64, at address: Int) throws {
        try validate(address: address, byteCount: 8)
        for index in 0..<8 {
            bytes[address + index] = UInt8((value >> ((7 - index) * 8)) & 0xFF)
        }
    }

    private func validate(address: Int, byteCount: Int) throws {
        guard address >= 0, byteCount >= 0, address <= bytes.count,
              byteCount <= bytes.count - address else {
            throw GuestMemoryError.addressOutOfBounds(address: address, byteCount: byteCount)
        }
    }
}
