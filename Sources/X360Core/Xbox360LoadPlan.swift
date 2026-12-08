import Foundation

public enum Xbox360LoadBlocker: Equatable {
    case xexImageTransformationRequired
    case isoFilesystemAndExecutableDiscoveryRequired
    case gdfxFilesystemAndExecutableDiscoveryRequired
    case gamesOnDemandSegmentIndexRequired
    case stfsMetadataAndTrustValidationRequired
    case unsupportedOrUnrecognizedFormat
}

public struct Xbox360LoadPlan: Equatable {
    public let format: Xbox360GameFormat
    public let inspection: Xbox360GameInspection?
    public let xexHeader: XEX2Header?
    public let isoMetadata: ISO9660VolumeMetadata?
    public let gdfxMetadata: GDFXVolumeMetadata?
    public let gdfxRootEntries: [GDFXDirectoryEntry]?
    public let gdfxDefaultXEX: GDFXDirectoryEntry?
    public let gdfxDefaultXEXHeader: XEX2Header?
    public let isoRootEntries: [ISO9660DirectoryRecord]?
    public let isoExecutableCandidates: [ISO9660ExecutableCandidate]?
    public let stfsMetadata: STFSMetadata?
    public let blocker: Xbox360LoadBlocker

    /// False until the complete system loader, kernel services and execution
    /// environment exist. Format recognition is never treated as boot success.
    public var canExecute: Bool { false }

    public static func prepare(url: URL) throws -> Xbox360LoadPlan {
        let inspection = Xbox360GameFormatInspector.inspect(url: url)

        switch inspection.format {
        case .xex:
            let header = inspection.isRecognized ? try XEX2Header.parse(fileURL: url) : nil
            return Xbox360LoadPlan(
                format: .xex,
                inspection: inspection,
                xexHeader: header,
                isoMetadata: nil,
                gdfxMetadata: nil,
                gdfxRootEntries: nil,
                gdfxDefaultXEX: nil,
                gdfxDefaultXEXHeader: nil,
                isoRootEntries: nil,
                isoExecutableCandidates: nil,
                stfsMetadata: nil,
                blocker: .xexImageTransformationRequired
            )
        case .iso:
            let metadata = inspection.isRecognized ? try? ISO9660VolumeMetadata.parse(fileURL: url) : nil
            let entries = metadata.flatMap {
                try? ISO9660DirectoryRecord.readRootDirectory(fileURL: url, volume: $0)
            }
            let executables = metadata.flatMap {
                try? ISO9660DirectoryRecord.findXEXFiles(fileURL: url, volume: $0)
            }
            return Xbox360LoadPlan(
                format: .iso,
                inspection: inspection,
                xexHeader: nil,
                isoMetadata: metadata,
                gdfxMetadata: nil,
                gdfxRootEntries: nil,
                gdfxDefaultXEX: nil,
                gdfxDefaultXEXHeader: nil,
                isoRootEntries: entries,
                isoExecutableCandidates: executables,
                stfsMetadata: nil,
                blocker: .isoFilesystemAndExecutableDiscoveryRequired
            )
        case .gdfx:
            let metadata = try? GDFXVolumeMetadata.parse(fileURL: url)
            let rootEntries = metadata.flatMap { try? GDFXDirectoryReader().readRoot(fileURL: url, volume: $0) }
            let defaultXEX = rootEntries.flatMap { entries in
                func find(_ entries: [GDFXDirectoryEntry]) -> GDFXDirectoryEntry? {
                    for entry in entries {
                        if !entry.isDirectory && entry.name.caseInsensitiveCompare("default.xex") == .orderedSame { return entry }
                        if let match = find(entry.children) { return match }
                    }
                    return nil
                }
                return find(entries)
            }
            let defaultXEXHeader = defaultXEX.flatMap { entry in
                entry.fileOffset.flatMap { try? XEX2Header.parse(fileURL: url, offset: $0) }
            }
            return Xbox360LoadPlan(
                format: .gdfx,
                inspection: inspection,
                xexHeader: nil,
                isoMetadata: nil,
                gdfxMetadata: metadata,
                gdfxRootEntries: rootEntries,
                gdfxDefaultXEX: defaultXEX,
                gdfxDefaultXEXHeader: defaultXEXHeader,
                isoRootEntries: nil,
                isoExecutableCandidates: nil,
                stfsMetadata: nil,
                blocker: .gdfxFilesystemAndExecutableDiscoveryRequired
            )
        case .god:
            return Xbox360LoadPlan(
                format: .god,
                inspection: inspection,
                xexHeader: nil,
                isoMetadata: nil,
                gdfxMetadata: nil,
                gdfxRootEntries: nil,
                gdfxDefaultXEX: nil,
                gdfxDefaultXEXHeader: nil,
                isoRootEntries: nil,
                isoExecutableCandidates: nil,
                stfsMetadata: nil,
                blocker: .gamesOnDemandSegmentIndexRequired
            )
        case .stfs:
            let metadata = inspection.isRecognized ? try? STFSMetadata.parse(fileURL: url) : nil
            return Xbox360LoadPlan(
                format: .stfs,
                inspection: inspection,
                xexHeader: nil,
                isoMetadata: nil,
                gdfxMetadata: nil,
                gdfxRootEntries: nil,
                gdfxDefaultXEX: nil,
                gdfxDefaultXEXHeader: nil,
                isoRootEntries: nil,
                isoExecutableCandidates: nil,
                stfsMetadata: metadata,
                blocker: .stfsMetadataAndTrustValidationRequired
            )
        case .unknown:
            return Xbox360LoadPlan(
                format: .unknown,
                inspection: inspection,
                xexHeader: nil,
                isoMetadata: nil,
                gdfxMetadata: nil,
                gdfxRootEntries: nil,
                gdfxDefaultXEX: nil,
                gdfxDefaultXEXHeader: nil,
                isoRootEntries: nil,
                isoExecutableCandidates: nil,
                stfsMetadata: nil,
                blocker: .unsupportedOrUnrecognizedFormat
            )
        }
    }
}
