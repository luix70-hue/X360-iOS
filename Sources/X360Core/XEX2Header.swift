import Foundation

public enum XEX2HeaderError: Error, Equatable {
    case dataTooSmall
    case invalidMagic
    case invalidOptionalHeaderCount
    case truncatedOptionalHeaders
}

/// Parses fixed XEX2 metadata only. No decryption, decompression or execution.
public struct XEX2Header: Equatable {
    public let moduleFlags: UInt32
    public let peDataOffset: UInt32
    public let securityInfoOffset: UInt32
    public let optionalHeaders: [UInt32: UInt32]

    public var entryPoint: UInt32? { optionalHeaders[0x0001_0100] }
    public var imageBaseAddress: UInt32? { optionalHeaders[0x0001_0201] }

    public static func parse(fileURL: URL) throws -> XEX2Header {
        try parse(fileURL: fileURL, offset: 0)
    }

    /// Parses an XEX2 header embedded at a bounded offset in a container.
    public static func parse(fileURL: URL, offset: UInt64) throws -> XEX2Header {
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        let fileSize = try handle.seekToEnd()
        let (headerEnd, overflow) = offset.addingReportingOverflow(24)
        guard !overflow, headerEnd <= fileSize else {
            throw XEX2HeaderError.dataTooSmall
        }
        try handle.seek(toOffset: offset)
        guard let fixedHeader = try handle.read(upToCount: 24), fixedHeader.count == 24 else {
            throw XEX2HeaderError.dataTooSmall
        }
        guard fixedHeader.prefix(4) == Data("XEX2".utf8) else {
            throw XEX2HeaderError.invalidMagic
        }
        let count = try fixedHeader.readBigEndianUInt32(at: 20)
        guard count <= 4096 else { throw XEX2HeaderError.invalidOptionalHeaderCount }
        let tableLength = Int(count) * 8
        let table: Data
        if tableLength == 0 {
            table = Data()
        } else {
            table = try handle.read(upToCount: tableLength) ?? Data()
        }
        guard table.count == tableLength else { throw XEX2HeaderError.truncatedOptionalHeaders }
        return try parse(fixedHeader + table)
    }

    public static func parse(_ data: Data) throws -> XEX2Header {
        guard data.count >= 24 else { throw XEX2HeaderError.dataTooSmall }
        guard data.prefix(4) == Data("XEX2".utf8) else { throw XEX2HeaderError.invalidMagic }
        let flags = try data.readBigEndianUInt32(at: 4)
        let peOffset = try data.readBigEndianUInt32(at: 8)
        let securityOffset = try data.readBigEndianUInt32(at: 16)
        let count = try data.readBigEndianUInt32(at: 20)
        guard count <= 4096 else { throw XEX2HeaderError.invalidOptionalHeaderCount }
        let tableBytes = Int(count) * 8
        guard tableBytes <= data.count - 24 else { throw XEX2HeaderError.truncatedOptionalHeaders }

        var headers: [UInt32: UInt32] = [:]
        for index in 0..<Int(count) {
            let offset = 24 + index * 8
            let key = try data.readBigEndianUInt32(at: offset)
            let value = try data.readBigEndianUInt32(at: offset + 4)
            headers[key] = value
        }
        return XEX2Header(moduleFlags: flags, peDataOffset: peOffset, securityInfoOffset: securityOffset, optionalHeaders: headers)
    }
}

private extension Data {
    func readBigEndianUInt32(at offset: Int) throws -> UInt32 {
        guard offset >= 0, offset <= count - 4 else { throw XEX2HeaderError.truncatedOptionalHeaders }
        return self[offset..<(offset + 4)].reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
    }
}
