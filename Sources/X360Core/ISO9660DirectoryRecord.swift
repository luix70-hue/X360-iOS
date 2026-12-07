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
            guard recordLength >= 34, offset + recordLength <= bytes.count else {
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
        try readDirectory(
            fileURL: fileURL,
            extent: volume.rootDirectoryExtent,
            size: volume.rootDirectorySize,
            blockSize: volume.logicalBlockSize,
            maximumBytes: maximumBytes,
            volumeSpaceSize: volume.volumeSpaceSize
        )
    }

    public static func findXEXFiles(
        fileURL: URL,
        volume: ISO9660VolumeMetadata,
        maximumDepth: Int = 8,
        maximumDirectories: Int = 256,
        maximumTotalBytes: UInt64 = 64 * 1_024 * 1_024
    ) throws -> [ISO9660ExecutableCandidate] {
        guard maximumDepth >= 0, maximumDirectories > 0, maximumTotalBytes > 0 else {
            throw ISO9660DirectoryError.invalidTraversalLimit
        }
        var queue: [(record: ISO9660DirectoryRecord, path: String, depth: Int)] = []
        let root = try readRootDirectory(fileURL: fileURL, volume: volume)
        var candidates: [ISO9660ExecutableCandidate] = []
        var scannedDirectories = 1
        var totalBytes = UInt64(volume.rootDirectorySize)
        var visited = Set<UInt32>([volume.rootDirectoryExtent])

        for record in root where record.name != "." && record.name != ".." {
            let path = record.name
            if record.isDirectory {
                queue.append((record, path, 1))
            } else if record.name.lowercased().hasSuffix(".xex") {
                candidates.append(ISO9660ExecutableCandidate(path: path, extentLocation: record.extentLocation, dataLength: record.dataLength))
            }
        }

        var cursor = 0
        while cursor < queue.count {
            let item = queue[cursor]
            cursor += 1
            if item.depth > maximumDepth { continue }
            guard scannedDirectories < maximumDirectories else {
                throw ISO9660DirectoryError.directoryTraversalLimitExceeded
            }
            guard visited.insert(item.record.extentLocation).inserted else { continue }

            let nextTotal = totalBytes.addingReportingOverflow(UInt64(item.record.dataLength))
            guard !nextTotal.overflow, nextTotal.partialValue <= maximumTotalBytes else {
                throw ISO9660DirectoryError.totalReadLimitExceeded
            }
            totalBytes = nextTotal.partialValue
            scannedDirectories += 1

            let entries = try readDirectory(
                fileURL: fileURL,
                extent: item.record.extentLocation,
                size: item.record.dataLength,
                blockSize: volume.logicalBlockSize,
                maximumBytes: UInt32(min(maximumTotalBytes, UInt64(UInt32.max))),
                volumeSpaceSize: volume.volumeSpaceSize
            )
            for entry in entries where entry.name != "." && entry.name != ".." {
                let path = item.path + "/" + entry.name
                if entry.isDirectory {
                    if item.depth < maximumDepth {
                        queue.append((entry, path, item.depth + 1))
                    }
                } else if entry.name.lowercased().hasSuffix(".xex") {
                    candidates.append(ISO9660ExecutableCandidate(
                        path: path,
                        extentLocation: entry.extentLocation,
                        dataLength: entry.dataLength
                    ))
                }
            }
        }
        return candidates
    }

    private static func readDirectory(
        fileURL: URL,
        extent: UInt32,
        size: UInt32,
        blockSize: UInt16,
        maximumBytes: UInt32,
        volumeSpaceSize: UInt32
    ) throws -> [ISO9660DirectoryRecord] {
        guard blockSize > 0 else { throw ISO9660DirectoryError.invalidBlockSize }
        guard size <= maximumBytes else { throw ISO9660DirectoryError.directoryTooLarge }
        let blockCount = (UInt64(size) + UInt64(blockSize) - 1) / UInt64(blockSize)
        let endBlock = UInt64(extent).addingReportingOverflow(blockCount)
        guard !endBlock.overflow, endBlock.partialValue <= UInt64(volumeSpaceSize) else {
            throw ISO9660DirectoryError.extentOutsideVolume
        }
        let offset = UInt64(extent) * UInt64(blockSize)
        let endOffset = offset.addingReportingOverflow(UInt64(size))
        guard !endOffset.overflow else { throw ISO9660DirectoryError.offsetOverflow }

        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        try handle.seek(toOffset: offset)
        guard let data = try handle.read(upToCount: Int(size)), data.count == Int(size) else {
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

public struct ISO9660ExecutableCandidate: Equatable {
    public let path: String
    public let extentLocation: UInt32
    public let dataLength: UInt32
}

public enum ISO9660DirectoryError: Error, Equatable {
    case invalidRecordLength
    case invalidFileIdentifier
    case mismatchedEndianFields
    case invalidBlockSize
    case directoryTooLarge
    case offsetOverflow
    case truncatedDirectory
    case extentOutsideVolume
    case invalidTraversalLimit
    case directoryTraversalLimitExceeded
    case totalReadLimitExceeded
}
