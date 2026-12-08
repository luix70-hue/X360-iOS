import Foundation

public struct GDFXDirectoryEntry: Equatable {
    public let name: String
    public let sector: UInt32
    public let size: UInt32
    public let attributes: UInt8
    public let fileOffset: UInt64?
    public let children: [GDFXDirectoryEntry]

    public var isDirectory: Bool { (attributes & 0x10) != 0 }
    public var isExecutable: Bool {
        !isDirectory && name.lowercased().hasSuffix(".xex")
    }
}

public struct GDFXDirectoryReader {
    public let maximumEntries: Int
    public let maximumDepth: Int
    public let maximumDirectoryBytes: UInt32

    public init(
        maximumEntries: Int = 100_000,
        maximumDepth: Int = 64,
        maximumDirectoryBytes: UInt32 = 32 * 1_024 * 1_024
    ) {
        self.maximumEntries = max(1, maximumEntries)
        self.maximumDepth = max(1, maximumDepth)
        self.maximumDirectoryBytes = max(13, maximumDirectoryBytes)
    }

    public func readRoot(fileURL: URL, volume: GDFXVolumeMetadata) throws -> [GDFXDirectoryEntry] {
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        let fileSize = try handle.seekToEnd()
        let rootOffset = volume.rootDirectoryOffset
        let rootSize = volume.rootDirectorySize
        guard rootSize <= maximumDirectoryBytes else {
            throw GDFXDirectoryReaderError.directoryTooLarge
        }
        let (rootEnd, overflow) = rootOffset.addingReportingOverflow(UInt64(rootSize))
        guard !overflow, rootEnd <= fileSize else {
            throw GDFXDirectoryReaderError.outOfBounds
        }
        try handle.seek(toOffset: rootOffset)
        guard let rootData = try handle.read(upToCount: Int(rootSize)), rootData.count == Int(rootSize) else {
            throw GDFXDirectoryReaderError.truncatedDirectory
        }

        var budget = maximumEntries
        return try readEntries(
            data: rootData,
            fileHandle: handle,
            fileSize: fileSize,
            gamePartitionOffset: volume.gamePartitionOffset,
            depth: 0,
            budget: &budget
        )
    }

    public func findDefaultXEX(fileURL: URL, volume: GDFXVolumeMetadata) throws -> GDFXDirectoryEntry? {
        let root = try readRoot(fileURL: fileURL, volume: volume)
        return findEntry(named: "default.xex", in: root)
    }

    private func findEntry(named target: String, in entries: [GDFXDirectoryEntry]) -> GDFXDirectoryEntry? {
        for entry in entries {
            if !entry.isDirectory && entry.name.caseInsensitiveCompare(target) == .orderedSame {
                return entry
            }
            if let found = findEntry(named: target, in: entry.children) {
                return found
            }
        }
        return nil
    }

    private func readEntries(
        data: Data,
        fileHandle: FileHandle,
        fileSize: UInt64,
        gamePartitionOffset: UInt64,
        depth: Int,
        budget: inout Int
    ) throws -> [GDFXDirectoryEntry] {
        guard depth <= maximumDepth else { throw GDFXDirectoryReaderError.maximumDepthExceeded }
        var results: [GDFXDirectoryEntry] = []
        var visited = Set<Int>()

        func visit(_ ordinal: Int) throws {
            guard ordinal >= 0, ordinal <= data.count / 4 else {
                throw GDFXDirectoryReaderError.invalidNodeIndex
            }
            let entryOffset = ordinal * 4
            guard entryOffset + 14 <= data.count else {
                throw GDFXDirectoryReaderError.truncatedDirectoryEntry
            }
            guard visited.insert(ordinal).inserted else {
                throw GDFXDirectoryReaderError.directoryCycle
            }

            let nodeLeft = readUInt16(data, entryOffset)
            let nodeRight = readUInt16(data, entryOffset + 2)
            if nodeLeft == 0xFFFF {
                let nextOrdinal = ((entryOffset / 2_048) + 1) * (2_048 / 4)
                if nextOrdinal < data.count / 4 {
                    try visit(nextOrdinal)
                }
                return
            }

            let sector = readUInt32(data, entryOffset + 4)
            let length = readUInt32(data, entryOffset + 8)
            let attributes = data[entryOffset + 12]
            let nameLength = Int(data[entryOffset + 13])
            guard entryOffset + 14 + nameLength <= data.count else {
                throw GDFXDirectoryReaderError.truncatedDirectoryEntry
            }
            guard nameLength > 0 else {
                throw GDFXDirectoryReaderError.invalidName
            }
            budget -= 1
            guard budget >= 0 else { throw GDFXDirectoryReaderError.maximumEntryCountExceeded }

            let nameBytes = data[(entryOffset + 14)..<(entryOffset + 14 + nameLength)]
            guard let name = String(bytes: nameBytes, encoding: .windowsCP1252), !name.isEmpty else {
                throw GDFXDirectoryReaderError.invalidName
            }

            let isDirectory = (attributes & 0x10) != 0
            let (relativeOffset, offsetOverflow) = UInt64(sector).multipliedReportingOverflow(by: 2_048)
            let (absoluteOffset, absoluteOverflow) = gamePartitionOffset.addingReportingOverflow(relativeOffset)
            guard !offsetOverflow, !absoluteOverflow else { throw GDFXDirectoryReaderError.outOfBounds }

            var children: [GDFXDirectoryEntry] = []
            var fileOffset: UInt64? = absoluteOffset
            if isDirectory {
                fileOffset = nil
                if length > 0 {
                    guard length <= maximumDirectoryBytes else { throw GDFXDirectoryReaderError.directoryTooLarge }
                    let (directoryEnd, endOverflow) = absoluteOffset.addingReportingOverflow(UInt64(length))
                    guard !endOverflow, directoryEnd <= fileSize else { throw GDFXDirectoryReaderError.outOfBounds }
                    try fileHandle.seek(toOffset: absoluteOffset)
                    guard let childData = try fileHandle.read(upToCount: Int(length)), childData.count == Int(length) else {
                        throw GDFXDirectoryReaderError.truncatedDirectory
                    }
                    children = try readEntries(
                        data: childData,
                        fileHandle: fileHandle,
                        fileSize: fileSize,
                        gamePartitionOffset: gamePartitionOffset,
                        depth: depth + 1,
                        budget: &budget
                    )
                }
            } else {
                let (fileEnd, fileOverflow) = absoluteOffset.addingReportingOverflow(UInt64(length))
                guard !fileOverflow, fileEnd <= fileSize else { throw GDFXDirectoryReaderError.outOfBounds }
            }

            results.append(GDFXDirectoryEntry(
                name: name,
                sector: sector,
                size: length,
                attributes: attributes,
                fileOffset: fileOffset,
                children: children
            ))

            if nodeLeft != 0 { try visit(Int(nodeLeft)) }
            if nodeRight != 0 { try visit(Int(nodeRight)) }
        }

        try visit(0)
        return results
    }

    private func readUInt16(_ data: Data, _ offset: Int) -> UInt16 {
        UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private func readUInt32(_ data: Data, _ offset: Int) -> UInt32 {
        UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }
}

public enum GDFXDirectoryReaderError: Error, Equatable {
    case outOfBounds
    case directoryTooLarge
    case truncatedDirectory
    case truncatedDirectoryEntry
    case invalidNodeIndex
    case directoryCycle
    case invalidName
    case maximumDepthExceeded
    case maximumEntryCountExceeded
}
