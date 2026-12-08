import Foundation

public struct ISO9660VolumeMetadata: Equatable {
    public let volumeIdentifier: String
    public let volumeSpaceSize: UInt32
    public let logicalBlockSize: UInt16
    public let rootDirectoryExtent: UInt32
    public let rootDirectorySize: UInt32

    public static func parse(fileURL: URL, maximumDescriptors: Int = 64) throws -> ISO9660VolumeMetadata {
        guard (1...256).contains(maximumDescriptors) else { throw ISO9660MetadataError.invalidDescriptorLimit }
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }

        let descriptorStart: UInt64 = 16 * 2_048
        for index in 0..<maximumDescriptors {
            try handle.seek(toOffset: descriptorStart + UInt64(index) * 2_048)
            guard let data = try handle.read(upToCount: 2_048), data.count == 2_048 else {
                throw ISO9660MetadataError.truncatedDescriptor
            }
            let bytes = [UInt8](data)
            guard bytes[1...5].elementsEqual(Array("CD001".utf8)), bytes[6] == 1 else {
                throw ISO9660MetadataError.invalidDescriptor
            }
            if bytes[0] == 1 { return try parsePrimaryVolumeDescriptor(data) }
            if bytes[0] == 255 { break }
        }
        throw ISO9660MetadataError.primaryVolumeDescriptorNotFound
    }

    public static func parsePrimaryVolumeDescriptor(_ data: Data) throws -> ISO9660VolumeMetadata {
        guard data.count == 2_048 else { throw ISO9660MetadataError.truncatedDescriptor }
        let b = [UInt8](data)
        guard b[0] == 1,
              b[1...5].elementsEqual(Array("CD001".utf8)),
              b[6] == 1 else { throw ISO9660MetadataError.invalidDescriptor }

        let volumeSpace = try pairedUInt32(b, littleOffset: 80, bigOffset: 84)
        let blockSize = try pairedUInt16(b, littleOffset: 128, bigOffset: 130)
        let rootRecordLength = Int(b[156])
        guard rootRecordLength >= 34, 156 + rootRecordLength <= b.count else {
            throw ISO9660MetadataError.invalidRootDirectoryRecord
        }
        let rootExtent = try pairedUInt32(b, littleOffset: 158, bigOffset: 162)
        let rootSize = try pairedUInt32(b, littleOffset: 166, bigOffset: 170)
        guard b[188] == 1, b[189] == 0, (b[181] & 0x02) != 0 else {
            throw ISO9660MetadataError.invalidRootDirectoryRecord
        }

        let rawIdentifier = String(decoding: b[40..<72], as: UTF8.self)
        let identifier = rawIdentifier.trimmingCharacters(in: CharacterSet(charactersIn: " \0"))
        guard blockSize > 0, volumeSpace > 0 else {
            throw ISO9660MetadataError.invalidVolumeGeometry
        }
        let rootBlockCount = (UInt64(rootSize) + UInt64(blockSize) - 1) / UInt64(blockSize)
        let rootEnd = UInt64(rootExtent).addingReportingOverflow(rootBlockCount)
        guard !rootEnd.overflow, rootEnd.partialValue <= UInt64(volumeSpace) else {
            throw ISO9660MetadataError.rootDirectoryOutsideVolume
        }
        return ISO9660VolumeMetadata(
            volumeIdentifier: identifier,
            volumeSpaceSize: volumeSpace,
            logicalBlockSize: blockSize,
            rootDirectoryExtent: rootExtent,
            rootDirectorySize: rootSize
        )
    }

    private static func pairedUInt32(_ bytes: [UInt8], littleOffset: Int, bigOffset: Int) throws -> UInt32 {
        let little = UInt32(bytes[littleOffset]) |
            (UInt32(bytes[littleOffset + 1]) << 8) |
            (UInt32(bytes[littleOffset + 2]) << 16) |
            (UInt32(bytes[littleOffset + 3]) << 24)
        let big = (UInt32(bytes[bigOffset]) << 24) |
            (UInt32(bytes[bigOffset + 1]) << 16) |
            (UInt32(bytes[bigOffset + 2]) << 8) |
            UInt32(bytes[bigOffset + 3])
        guard little == big else { throw ISO9660MetadataError.mismatchedEndianFields }
        return little
    }

    private static func pairedUInt16(_ bytes: [UInt8], littleOffset: Int, bigOffset: Int) throws -> UInt16 {
        let little = UInt16(bytes[littleOffset]) | (UInt16(bytes[littleOffset + 1]) << 8)
        let big = (UInt16(bytes[bigOffset]) << 8) | UInt16(bytes[bigOffset + 1])
        guard little == big else { throw ISO9660MetadataError.mismatchedEndianFields }
        return little
    }
}

public enum ISO9660MetadataError: Error, Equatable {
    case invalidDescriptorLimit
    case truncatedDescriptor
    case invalidDescriptor
    case primaryVolumeDescriptorNotFound
    case invalidRootDirectoryRecord
    case invalidVolumeGeometry
    case rootDirectoryOutsideVolume
    case mismatchedEndianFields
}
