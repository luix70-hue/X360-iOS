import Foundation
import XCTest
@testable import X360Core

final class EngineBackendTests: XCTestCase {
    func testXeniOSAdapterReportsUnavailableUntilNativeBridgeIsLinked() throws {
        let backend = XeniOSEngineBackend()
        let url = URL(fileURLWithPath: "/tmp/example.iso")
        XCTAssertEqual(backend.descriptor.name, "XeniOS")
        XCTAssertNil(backend.descriptor.version)
        XCTAssertFalse(backend.descriptor.isConnected)
        XCTAssertEqual(try backend.prepareGame(at: url), .unavailable("The XeniOS native C++ engine has not been linked to this app yet."))
    }

    func testXeniOSAdapterDelegatesPreparationToNativeBridge() throws {
        let bridge = TestXeniOSBridge(result: .requiresRuntimeSetup("JIT is not enabled"))
        let backend = XeniOSEngineBackend(bridge: bridge)
        let url = URL(fileURLWithPath: "/tmp/example.iso")
        XCTAssertTrue(backend.descriptor.isConnected)
        XCTAssertEqual(backend.descriptor.version, "test-build")
        XCTAssertEqual(try backend.prepareGame(at: url), .requiresRuntimeSetup("JIT is not enabled"))
        XCTAssertEqual(bridge.lastPreparedURL, url)
    }
}

private final class TestXeniOSBridge: XeniOSNativeBridge {
    let result: EnginePreparationResult
    private(set) var lastPreparedURL: URL?
    init(result: EnginePreparationResult) { self.result = result }
    var engineVersion: String { "test-build" }
    func prepareGame(at url: URL) throws -> EnginePreparationResult {
        lastPreparedURL = url
        return result
    }
}
