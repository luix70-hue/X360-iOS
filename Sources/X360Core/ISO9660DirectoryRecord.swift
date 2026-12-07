import Foundation

public struct ISO9660DirectoryRecord: Equatable {
    public let name: String
    public let extentLocation: UInt32
    public let dataLength: UInt32
    public let isDirectory: Bool
    public let isHidden: Bool

    public static func parseRecords(_ data: Data) throws -> [ISO9660DirectoryRecord] {
        let bytes = [UInt8](data)
        var records: [ISO9660DirectoryRecord] = []
        var offset = 0

        while offset < bytes.count {
            let recordLength = Int(bytes[offset])
            if recordLength == 0 {
                let nextBlock = ((offset / 2_048) + 1) * 2_048
                offset = min(nextBlock, bytes.count)
                continue
            }
            guard recordLength >= 34,
                  offset + recordLength <= bytes.count else {
                throw ISO9660DirectoryError.invalidRecordLength
            }

            let record = Array(bytes[offset..<(offset + recordLength)])
            let identifierLength = Int(record[32])
            guard identifierLength > 0, 33 + identifierLength <= record.count else {
                throw ISO9660DirectoryError.invalidFileIdentifier
            }

            let extent = try pairedUInt32(record, littleOffset: 2, bigOffset: 6)
            let length = try pairedUInt32(record, littleOffset: 10, bigOffset: 14)
            let identifierBytes = Array(record[33..<(33 + identifierLength)])
            let name: String
            if identifierLength == 1 && identifierBytes[0] == 0 {
                name = "."
            } else if identifierLength == 1 && identifierBytes[0] == 1 {
                name = ".."
            } else {
                let raw = String(decoding: identifierBytes, as: UTF8.self)
                name = raw.replacingOccurrences(of: #";[0-9]+$"#, with: "", options: .regularExpression)
                    .trimmingCharacters(in: CharacterSet(charactersIn: "."))
            }

            records.append(ISO9660DirectoryRecord(
                name: name,
                extentLocation: extent,
                dataLength: length,
                isDirectory: (record[25] & 0x02) != 0,
                isHidden: (record[25] & 0x01) != 0
            ))
            offset += recordLength
        }
        return records
    }

    public static func readRootDirectory(
        fileURL: URL,
        volume: ISO9660VolumeMetadata,
        maximumBytes: UInt32 = 16 * 1_024 * 1_024
    ) throws -> [ISO9660DirectoryRecord] {
        guard volume.logicalBlockSize > 0 else { throw ISO9660DirectoryError.invalidBlockSize }
        guard volume.rootDirectorySize <= maximumBytes else { throw ISO9660DirectoryError.directoryTooLarge }
        let offset = UInt64(volume.rootDirectoryExtent) * UInt64(volume.logicalBlockSize)
        let end = offset.addingReportingOverflow(UInt64(volume.rootDirectorySize))
        guard !end.overflow else { throw ISO9660DirectoryError.offsetOverflow }

        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        try handle.seek(toOffset: offset)
        guard let data = try handle.read(upToCount: Int(volume.rootDirectorySize)),
              data.count == Int(volume.rootDirectorySize) else {
            throw ISO9660DirectoryError.truncatedDirectory
        }
        return try parseRecords(data)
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
        guard little == big else { throw ISO9660DirectoryError.mismatchedEndianFields }
        return little
    }
}

public enum ISO9660DirectoryError: Error, Equatable {
    case invalidRecordLength
    case invalidFileIdentifier
    case mismatchedEndianFields
    case invalidBlockSize
    case directoryTooLarge
    case offsetOverflow
    case truncatedDirectory
}
