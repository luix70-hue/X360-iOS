import Foundation

public enum Xbox360GameFormat: String, Equatable {
    case xex
    case iso
    case god
    case stfs
    case unknown
}

public struct Xbox360GameInspection: Equatable {
    public let format: Xbox360GameFormat
    public let isRecognized: Bool
    public let detail: String
}

/// Identifies common Xbox 360 container signatures. This does not decrypt,
/// authenticate, mount, or execute game content.
public enum Xbox360GameFormatInspector {
    public static func inspect(url: URL) -> Xbox360GameInspection {
        let ext = url.pathExtension.lowercased()

        if url.hasDirectoryPath || (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
            if isGODDirectory(url) {
                return Xbox360GameInspection(format: .god, isRecognized: true, detail: "GOD · estructura de carpeta detectada")
            }
            return Xbox360GameInspection(format: .unknown, isRecognized: false, detail: "Carpeta · formato por identificar")
        }

        if let handle = try? FileHandle(forReadingFrom: url) {
            defer { try? handle.close() }

            if let magic = try? handle.read(upToCount: 4), magic == Data("XEX2".utf8) {
                return Xbox360GameInspection(format: .xex, isRecognized: true, detail: "XEX · cabecera XEX2 detectada")
            }

            try? handle.seek(toOffset: 0)
            if let magic = try? handle.read(upToCount: 4), magic == Data("CON ".utf8) ||
                magic == Data("LIVE".utf8) || magic == Data("PIRS".utf8) {
                return Xbox360GameInspection(format: .stfs, isRecognized: true, detail: "STFS · contenedor Xbox detectado")
            }

            if let size = try? handle.seekToEnd(), size > 32_772 {
                try? handle.seek(toOffset: 32_768)
                if let signature = try? handle.read(upToCount: 5), signature == Data("CD001".utf8) {
                    return Xbox360GameInspection(format: .iso, isRecognized: true, detail: "ISO · firma ISO-9660 detectada")
                }
            }
        }

        if ext == "iso" {
            return Xbox360GameInspection(format: .iso, isRecognized: false, detail: "ISO · extensión detectada, firma no confirmada")
        }
        if ext == "xex" {
            return Xbox360GameInspection(format: .xex, isRecognized: false, detail: "XEX · extensión detectada, cabecera no confirmada")
        }
        if ["con", "live", "pirs"].contains(ext) {
            return Xbox360GameInspection(format: .stfs, isRecognized: false, detail: "STFS · extensión detectada, cabecera no confirmada")
        }
        return Xbox360GameInspection(format: .unknown, isRecognized: false, detail: "Formato no reconocido")
    }

    private static func isGODDirectory(_ url: URL) -> Bool {
        let name = url.lastPathComponent.lowercased()
        guard name == "00007000" || name.hasSuffix(".data") else { return false }
        let children = (try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []
        return children.contains(where: { $0 == "00000000" || $0.hasSuffix(".data") || $0.range(of: "^[0-9a-fA-F]{8}$", options: .regularExpression) != nil })
    }
}
