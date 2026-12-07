import Foundation

public enum Xbox360ContentKind: String, Equatable {
    case downloadableContent
    case titleUpdate
    case savedGame
}

public struct Xbox360ContentPathInfo: Equatable {
    public let kind: Xbox360ContentKind
    public let titleID: String?
    public let contentDirectory: String
}

/// Classifies Xbox 360 content directory markers from a path only.
/// Both POSIX and Windows separators are accepted; no package is installed or modified.
public enum Xbox360ContentDirectoryScanner {
    private static let markers: [String: Xbox360ContentKind] = [
        "00000002": .downloadableContent,
        "000B0000": .titleUpdate,
        "00000001": .savedGame
    ]

    public static func inspect(path: String) -> Xbox360ContentPathInfo? {
        let normalizedPath = path.replacingOccurrences(of: "\\", with: "/")
        let components = normalizedPath
            .split(separator: "/", omittingEmptySubsequences: true)
            .map { String($0).uppercased() }

        for index in components.indices.reversed() {
            guard let kind = markers[components[index]] else { continue }
            guard index > 0, let titleID = normalizedTitleID(components[index - 1]) else { continue }
            return Xbox360ContentPathInfo(
                kind: kind,
                titleID: titleID,
                contentDirectory: components[index]
            )
        }
        return nil
    }

    private static func normalizedTitleID(_ value: String) -> String? {
        guard value.count == 8, value.allSatisfy({ $0.isHexDigit }) else { return nil }
        return value
    }
}
