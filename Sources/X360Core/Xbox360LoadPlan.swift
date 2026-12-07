import Foundation

public enum Xbox360LoadBlocker: Equatable {
    case xexImageTransformationRequired
    case isoFilesystemAndExecutableDiscoveryRequired
    case gamesOnDemandSegmentIndexRequired
    case stfsMetadataAndTrustValidationRequired
    case unsupportedOrUnrecognizedFormat
}

public struct Xbox360LoadPlan: Equatable {
    public let format: Xbox360GameFormat
    public let inspection: Xbox360GameInspection?
    public let xexHeader: XEX2Header?
    public let isoMetadata: ISO9660VolumeMetadata?
    public let isoRootEntries: [ISO9660DirectoryRecord]?
    public let isoExecutableCandidates: [ISO9660ExecutableCandidate]?
    public let stfsMetadata: STFSMetadata?
    public let blocker: Xbox360LoadBlocker

    /// False until the complete system loader, kernel services and execution
    /// environment exist. Format recognition is never treated as boot success.
    public var canExecute: Bool { false }

    public static func prepare(url: URL) throws -> Xbox360LoadPlan {
        let inspection = try? GameFileInspector.inspect(url: url)
        let format = Xbox360GameFormatInspector.inspect(url: url)

        switch format.format {
        case .xex:
            let header = format.isRecognized ? try XEX2Header.parse(fileURL: url) : nil
            return Xbox360LoadPlan(
                format: .xex,
                inspection: inspection,
                xexHeader: header,
                isoMetadata: nil,
                isoRootEntries: nil,
                isoExecutableCandidates: nil,
                stfsMetadata: nil,
                blocker: .xexImageTransformationRequired
            )
        case .iso:
            let metadata = format.isRecognized ? try? ISO9660VolumeMetadata.parse(fileURL: url) : nil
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
                isoRootEntries: entries,
                isoExecutableCandidates: executables,
                stfsMetadata: nil,
                blocker: .isoFilesystemAndExecutableDiscoveryRequired
            )
        case .god:
            return Xbox360LoadPlan(
                format: .god,
                inspection: inspection,
                xexHeader: nil,
                isoMetadata: nil,
                isoRootEntries: nil,
                isoExecutableCandidates: nil,
                stfsMetadata: nil,
                blocker: .gamesOnDemandSegmentIndexRequired
            )
        case .stfs:
            let metadata = format.isRecognized ? try? STFSMetadata.parse(fileURL: url) : nil
            return Xbox360LoadPlan(
                format: .stfs,
                inspection: inspection,
                xexHeader: nil,
                isoMetadata: nil,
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
                isoRootEntries: nil,
                isoExecutableCandidates: nil,
                stfsMetadata: nil,
                blocker: .unsupportedOrUnrecognizedFormat
            )
        }
    }
}
