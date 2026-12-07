import Foundation

/// Result of asking an emulator backend whether a game can be prepared.
/// This is separate from file-format recognition.
public enum EnginePreparationResult: Equatable {
    case ready
    case requiresRuntimeSetup(String)
    case unsupported(String)
    case unavailable(String)
}

public struct EngineBackendDescriptor: Equatable {
    public let name: String
    public let version: String?
    public let isConnected: Bool

    public init(name: String, version: String? = nil, isConnected: Bool) {
        self.name = name
        self.version = version
        self.isConnected = isConnected
    }
}

/// Stable Swift boundary for a future native emulator implementation.
public protocol Xbox360EngineBackend {
    var descriptor: EngineBackendDescriptor { get }
    func prepareGame(at url: URL) throws -> EnginePreparationResult
}

/// Implement this in an Objective-C++ target that wraps XeniOS C++ APIs.
public protocol XeniOSNativeBridge: AnyObject {
    var engineVersion: String { get }
    func prepareGame(at url: URL) throws -> EnginePreparationResult
}

/// Adapter delegates only when a real native bridge is injected.
/// Without one, it reports unavailable and never claims a game can boot.
public final class XeniOSEngineBackend: Xbox360EngineBackend {
    private let bridge: XeniOSNativeBridge?

    public init(bridge: XeniOSNativeBridge? = nil) {
        self.bridge = bridge
    }

    public var descriptor: EngineBackendDescriptor {
        guard let bridge else {
            return EngineBackendDescriptor(name: "XeniOS", version: nil, isConnected: false)
        }
        return EngineBackendDescriptor(name: "XeniOS", version: bridge.engineVersion, isConnected: true)
    }

    public func prepareGame(at url: URL) throws -> EnginePreparationResult {
        guard let bridge else {
            return .unavailable("The XeniOS native C++ engine has not been linked to this app yet.")
        }
        return try bridge.prepareGame(at: url)
    }
}
