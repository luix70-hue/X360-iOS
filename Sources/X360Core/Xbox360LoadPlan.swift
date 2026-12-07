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
    public let stfsMetadata: STFSMetadata?
    public let blocker: Xbox360LoadBlocker

    /// False until the complete system loader, kernel services and execution
    /// environment exist. Format recognition is never treated as boot success.
    public var canExecute: Bool { false }

    public static func prepare(url: URL) throws -> Xbox360LoadPlan {
        let inspection = try? GameFileInspector.inspect(url: url)
        let format = Xbox360GameFormatInspector.inspect(url: url)
        var parsedHeader: XEX2Header?

        switch format.format {
        case .xex:
            if format.isRecognized {
                parsedHeader = try XEX2Header.parse(fileURL: url)
            }
            return Xbox360LoadPlan(
                format: .xex,
                inspection: inspection,
                xexHeader: parsedHeader,
                stfsMetadata: nil,
                blocker: .xexImageTransformationRequired
            )
        case .iso:
            return Xbox360LoadPlan(
                format: .iso,
                inspection: inspection,
                xexHeader: nil,
                stfsMetadata: nil,
                blocker: .isoFilesystemAndExecutableDiscoveryRequired
            )
        case .god:
            return Xbox360LoadPlan(
                format: .god,
                inspection: inspection,
                xexHeader: nil,
                blocker: .godSegmentIndexRequired
            )
        case .stfs:
            return Xbox360LoadPlan(
                format: .stfs,
                inspection: inspection,
                xexHeader: nil,
                blocker: .stfsMetadataAndTrustValidationRequired
            )
        case .unknown:
            return Xbox360LoadPlan(
                format: .unknown,
                inspection: inspection,
                xexHeader: nil,
                blocker: .unsupportedOrUnrecognizedFormat
            )
        }
    }
}
