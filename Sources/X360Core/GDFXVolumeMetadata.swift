import Foundation

public struct GDFXVolumeMetadata: Equatable {
    public let gamePartitionOffset: UInt64
    public let rootDirectorySector: UInt32
    public let rootDirectorySize: UInt32

    public var rootDirectoryOffset: UInt64 {
        gamePartitionOffset + UInt64(rootDirectorySector) * 2_048
    }

    private static let sectorSize: UInt64 = 2_048
    private static let magic = Data("MICROSOFT*XBOX*MEDIA".utf8)
    private static let candidatePartitionOffsets: [UInt64] = [
        0x00000000, 0x0000FB20, 0x00020600, 0x02080000, 0x0FD90000
    ]
    private static let maximumRootDirectorySize: UInt32 = 32 * 1_024 * 1_024

    /// Reads the GDFX volume marker and root-directory geometry only.
    /// It does not parse directory entries, extract files, or execute content.
    public static func parse(fileURL: URL) throws -> GDFXVolumeMetadata {
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        let fileSize = try handle.seekToEnd()

        for partitionOffset in candidatePartitionOffsets {
            let (magicOffset, magicOverflow) = partitionOffset.addingReportingOverflow(32 * sectorSize)
            guard !magicOverflow else { continue }
            let (headerEnd, headerOverflow) = magicOffset.addingReportingOverflow(28)
            guard !headerOverflow, headerEnd <= fileSize else { continue }

            try handle.seek(toOffset: magicOffset)
            guard let header = try handle.read(upToCount: 28), header.count == 28,
                  header.prefix(20) == magic else { continue }

            let rootSector = readLittleEndianUInt32(header, at: 20)
            let rootSize = readLittleEndianUInt32(header, at: 24)
            guard rootSize >= 13, rootSize <= maximumRootDirectorySize else { continue }

            let (rootRelativeOffset, relativeOverflow) = UInt64(rootSector)
                .multipliedReportingOverflow(by: sectorSize)
            guard !relativeOverflow else { continue }
            let (rootOffset, offsetOverflow) = partitionOffset
                .addingReportingOverflow(rootRelativeOffset)
            guard !offsetOverflow else { continue }
            let (rootEnd, endOverflow) = rootOffset.addingReportingOverflow(UInt64(rootSize))
            guard !endOverflow, rootEnd <= fileSize else { continue }

            return GDFXVolumeMetadata(
                gamePartitionOffset: partitionOffset,
                rootDirectorySector: rootSector,
                rootDirectorySize: rootSize
            )
        }

        throw GDFXVolumeMetadataError.invalidOrMissingVolume
    }

    private static func readLittleEndianUInt32(_ data: Data, at offset: Int) -> UInt32 {
        UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }
}

public enum GDFXVolumeMetadataError: Error, Equatable {
    case invalidOrMissingVolume
}
