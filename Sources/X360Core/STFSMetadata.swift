import Foundation

public struct STFSMetadata: Equatable {
    public let signature: String
    public let contentType: UInt32
    public let titleID: UInt32

    public var titleIDHex: String {
        String(format: "%08X", titleID)
    }

    /// Parses only fixed metadata fields. It does not validate package trust,
    /// signatures, licenses, block hashes, or content integrity.
    public static func parse(_ data: Data) throws -> STFSMetadata {
        guard data.count >= minimumHeaderBytes else {
            throw STFSMetadataError.truncatedHeader
        }

        let signatureBytes = data.prefix(4)
        guard let signature = String(data: signatureBytes, encoding: .ascii),
              ["CON ", "LIVE", "PIRS"].contains(signature) else {
            throw STFSMetadataError.invalidSignature
        }

        return STFSMetadata(
            signature: signature,
            contentType: try readUInt32(data, at: contentTypeOffset),
            titleID: try readUInt32(data, at: titleIDOffset)
        )
    }

    /// Reads just enough bytes for the fixed fields instead of loading a package.
    public static func parse(fileURL: URL) throws -> STFSMetadata {
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        guard let header = try handle.read(upToCount: minimumHeaderBytes),
              header.count >= minimumHeaderBytes else {
            throw STFSMetadataError.truncatedHeader
        }
        return try parse(header)
    }

    private static let contentTypeOffset = 0x344
    private static let titleIDOffset = 0x360
    private static let minimumHeaderBytes = titleIDOffset + 4

    private static func readUInt32(_ data: Data, at offset: Int) throws -> UInt32 {
        guard offset >= 0, offset + 4 <= data.count else {
            throw STFSMetadataError.truncatedHeader
        }
        return (UInt32(data[offset]) << 24)
            | (UInt32(data[offset + 1]) << 16)
            | (UInt32(data[offset + 2]) << 8)
            | UInt32(data[offset + 3])
    }
}

public enum STFSMetadataError: Error, Equatable {
    case invalidSignature
    case truncatedHeader
}
