import Foundation

public enum Xbox360FileFormat: String, Equatable {
    case discImageISO
    case executableXEX
    case gamesOnDemand
    case signedPackageCON
    case signedPackageLIVE
    case signedPackagePIRS
    case unknown
}

public enum GameFileInspectionStatus: Equatable {
    case recognized
    case unsupportedFormat
    case exceedsSizeLimit
}

public struct GameFileInspection: Equatable {
    public let fileName: String
    public let sizeBytes: Int64
    public let format: Xbox360FileFormat
    public let status: GameFileInspectionStatus

    public var sizeGiB: Double {
        Double(sizeBytes) / 1_073_741_824.0
    }
}

/// Reads file metadata only. It never loads a game image into memory.
public enum GameFileInspector {
    public static let defaultMaximumSizeBytes: Int64 = 400 * 1_073_741_824

    public static func inspect(
        url: URL,
        maximumSizeBytes: Int64 = defaultMaximumSizeBytes
    ) throws -> GameFileInspection {
        let values = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard values.isRegularFile == true, let fileSize = values.fileSize else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }

        let size = Int64(fileSize)
        let ext = url.pathExtension.lowercased()
        let format: Xbox360FileFormat
        switch ext {
        case "iso": format = .discImageISO
        case "xex": format = .executableXEX
        case "god": format = .gamesOnDemand
        case "con": format = .signedPackageCON
        case "live": format = .signedPackageLIVE
        case "pirs": format = .signedPackagePIRS
        default: format = .unknown
        }

        let status: GameFileInspectionStatus
        if size > maximumSizeBytes {
            status = .exceedsSizeLimit
        } else if format == .unknown {
            status = .unsupportedFormat
        } else {
            status = .recognized
        }

        return GameFileInspection(
            fileName: url.lastPathComponent,
            sizeBytes: size,
            format: format,
            status: status
        )
    }
}
